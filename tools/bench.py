#!/usr/bin/env python3
"""Measures both faces, old versions beside NOW. All copies are made in a temporary folder: the old versions from git,
NOW from the working tree, with what is not committed.

tools/bench.py time [device ...]   redraw times: one app (tools/Bench.mc) with all versions taking turns
tools/bench.py prg                 the same app for the Forerunner 965, as bin/TFBench.prg
tools/bench.py fonts [time]        the working tree twice, with the watch's Roboto Condensed (VECTOR) and with the
                                   bundled one (BITMAP), for the Forerunner 965 as bin/TFFonts.prg, or in the simulator
tools/bench.py faces               the real faces of the working tree for the Forerunner 965, with the profiler and
                                   under test names: bin/TFTest.prg and bin/PilotTest.prg
tools/bench.py profile [file.PRF]  time per function of NOW: builds bin/TFProf.prg with its debug file, runs it and
                                   reads the profile. With a file: reads the one the watch wrote for that build,
                                   or for one of "faces"
tools/bench.py memory              memory of the real watch faces, and the size of their files
tools/bench.py budget              share of the watchdog that the heaviest redraws of NOW use

Everything is signed with TimeFirst's key.
"""
import bisect, collections, hashlib, io, random, re, shutil, statistics, subprocess, sys, tarfile, time
from pathlib import Path

# Nothing new in tools/ besides what is checked in.
sys.dont_write_bytecode = True
import watch

ROOT = watch.ROOT
BENCH = watch.WORK / 'bench'
# Name, folder, class of the app, and the versions: label and tag, None for the working tree. The first one is the
# baseline in docs/performance.md, the middle one the last release. Up to 1.10.0 TimeFirst's tags have no name in front.
APPS = [
    ('TF', 'timefirst', 'TimeFirstApp', [('1.8.0', 'v1.8.0'), ('1.10.1', 'timefirst-v1.10.1'), ('NOW', None)]),
    ('Pilot', 'pilot', 'TimeFirstPilotApp', [('1.8.0', 'pilot-v1.8.0'), ('1.10.1', 'pilot-v1.10.1'), ('NOW', None)]),
]
# The Forerunner 255S has half the watchdog of the others.
BUDGET_DEVICES = ['fr965', 'fr265s', 'fenix7', 'fr255s']
# A moment for the builds that need a fixed one.
MOMENT = 'Gregorian.moment({:year => 2026, :month => 6, :day => 15, :hour => 8, :minute => 8})'


def extract(part, app, label, tag):
    """A fresh copy of one version, laid out as before the two apps had one repository."""
    folder = BENCH / 'src' / f'{app}-{label}'
    if not tag:
        return watch.flat(part, folder)
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    archive = subprocess.run(['git', '-C', ROOT, 'archive', tag], capture_output=True, check=True).stdout
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        tar.extractall(folder, filter='data')
    if not (folder / 'shared').exists():
        return folder
    return watch.flat(part, BENCH / 'src' / f'{app}-{label}-flat', folder)


def versions():
    return [(app, column, label, kind, extract(part, app, label, tag))
            for app, part, kind, list_ in APPS for column, (label, tag) in enumerate(list_)]


def font_versions():
    """NOW twice, on a watch that can do both. The bitmap one gets the files that the watches without the font get."""
    found = []
    for app, part, kind, list_ in APPS:
        for column, label in ((0, 'VECTOR'), (2, 'BITMAP')):
            folder = extract(part, app, label, None)
            if label == 'BITMAP':
                shutil.copy(folder / 'source-bitmap/Font.mc', folder / 'source-vector/Font.mc')
            found.append((app, column, label, kind, folder))
    return found


def replace(text, old, new, file, needed=True):
    if needed and old not in text:
        sys.exit(f'Not in {file}: {old}')
    return text.replace(old, new)


def module(name, folder, app_class, device):
    """One version as a module: the face as a plain view with the clock and the settings of the bench."""
    imports, bodies = set(), []
    for file in watch.sources(folder, device):
        text = file.read_text()
        imports.update(re.findall(r'^import .*;$', text, re.M))
        text = re.sub(r'^import .*;\n', '', text, flags=re.M)
        if file.stem == app_class:
            for base in ('Application.AppBase', 'WatchUi.WatchFaceDelegate'):
                text, found = re.subn(rf'^class \w+ extends {re.escape(base)} \{{.*?^\}}\n', '', text,
                                      flags=re.M | re.S)
                if found != 1:
                    sys.exit(f'No class extends {base} in {file}')
        bodies.append(f'// {file.parent.name}/{file.name}\n{text}')
    body = '\n'.join(bodies)
    for old, new, needed in [
            ('extends WatchUi.WatchFace {', 'extends BenchFace {', True),
            ('WatchFace.initialize();', 'BenchFace.initialize();', True),
            ('Application.Storage.getValue(index) as Number?', 'benchSetting(index)', True),
            ('Time.now()', 'benchNow()', True),
            ('System.getClockTime()', 'benchClock()', True),
            # Without its bitmaps a face draws on: the times would be those of something else.
            ('// Works without them.', 'benchFailed(e);', True),
            # Only Pilot: no redraws besides ours, and a second hand that stands where the clock says.
            ('_timer.start(method(:tick), 125, true);', '', 'Pilot' in app_class),
            ('System.getTimer()', 'benchTimer()', 'Pilot' in app_class)]:
        body = replace(body, old, new, folder.name, needed)
    # Only a watch face may read complications: fixed values instead, and nothing to open.
    for pattern, new in [
            (r'(?s)^(    protected function read\(type as Number\) as Complications\.Value\? \{\n).*?^(    \}\n)',
             r'\1        return benchValue(type);\n\2'),
            (r'(?s)^(function complicationOf\(type as Number\) as Complication\? \{\n).*?^(\}\n)',
             r'\1    return null;\n\2'),
            (r'^ *Complications\.exitTo\(.*\n', '')]:
        body, found = re.subn(pattern, new, body, flags=re.M)
        if found != 1:
            sys.exit(f'Not in {folder.name}: {pattern}')
    imports = '\n'.join(sorted(imports))
    return f'{imports}\n\nmodule {name} {{\n{body}\n}}\n', 'var dialBack ' in body


def manifest(app_id, device, entry, kind, head):
    """The manifest of NOW for one device. An app may not ask for ComplicationSubscriber, the faces' only permission:
    with ComplicationPublisher it knows the types, but cannot read them."""
    text = (head / 'manifest.xml').read_text()
    if kind != 'watchface':
        text = text.replace('ComplicationSubscriber', 'ComplicationPublisher')
    text = re.sub(r' id="[0-9A-F]{32}"', f' id="{app_id}"', text, count=1)
    text = re.sub(r'entry="\w+"', f'entry="{entry}"', text)
    text = text.replace('type="watchface"', f'type="{kind}"')
    return re.sub(r'<iq:products>.*</iq:products>', f'<iq:products><iq:product id="{device}"/></iq:products>', text,
                  flags=re.S)


def app_id(name):
    return hashlib.md5(name.encode()).hexdigest().upper()


def program(all_versions, device, name='TF Bench', profile=False, rounds=5):
    """The bench for one device, ready to compile. For the profiler with one round, the versions one after the other."""
    folder = BENCH / (name.replace(' ', '') + '-' + device)
    shutil.rmtree(folder, ignore_errors=True)
    (folder / 'source').mkdir(parents=True)
    head = next(f for app, column, label, kind, f in all_versions if app == 'TF' and label in ('NOW', 'VECTOR'))
    shutil.copytree(head / 'resources', folder / 'resources')
    strings = folder / 'resources/strings/strings.xml'
    strings.write_text(re.sub(r'(<string id="AppName">)[^<]*', r'\g<1>' + name, strings.read_text()))
    main = (ROOT / 'tools/Bench.mc').read_text()
    main = replace(main, 'const ROUNDS = 5;', f'const ROUNDS = {rounds};', 'Bench.mc')
    if profile:
        # Few calls, or the file grows to many megabytes.
        main = replace(main, 'const CALLS = 6;', 'const CALLS = 2;', 'Bench.mc')
    (folder / 'source/Bench.mc').write_text(main)
    created, dials, loads = [], [], []
    for i, (app, column, label, kind, source) in enumerate(all_versions):
        # The profiler and crash reports show this name.
        part = f'{app}_{label.replace(".", "_")}'
        text, dial = module(part, source, kind, device)
        (folder / 'source' / f'{part}.mc').write_text(text)
        created.append(f'        case {i}: return new {part}.FaceView();')
        # The fonts that the face asks for, old versions have font() too.
        calls = sorted(set(re.findall(r'= (font\("\w+", \d+\));', text)))
        loads.append(f'        case {i}:\n' + ''.join(f'            {part}.{c};\n' for c in calls) + '            break;')
        if dial:
            dials.append(f'    {part}.dialBack = null;')

    def constant(name, values):
        return f'const {name} = [{", ".join(values)}]'

    (folder / 'source/Versions.mc').write_text('\n'.join([
        'import Toybox.Lang;', '',
        constant('VERSIONS', [f'"{v[0]} {v[2]}"' for v in all_versions]) + ' as Array<String>;',
        constant('APPS', [str(int(v[0] == 'Pilot')) for v in all_versions]) + ' as Array<Number>;',
        constant('COLUMNS', [str(v[1]) for v in all_versions]) + ' as Array<Number>;',
        f'// Stored results of another build do not count.\nconst BUILD = {random.randrange(1 << 30)};',
        f'const PROFILE = {str(profile).lower()};', '',
        'function newFace(v as Number) as BenchFace {', '    switch (v) {', *created, '    }',
        '    throw new Lang.InvalidValueException("version");', '}', '',
        'function loadFonts(v as Number) as Void {', '    switch (v) {', *loads, '    }', '}', '',
        '// Of all versions: each takes up graphics memory that the next one needs.',
        'function dropDials() as Void {', *dials, '}', '']))
    (folder / 'manifest.xml').write_text(manifest(app_id(name), device, 'BenchApp', 'watch-app', head))
    if any(v[2] == 'BITMAP' for v in all_versions):
        shutil.copytree(head / 'fonts-454', folder / 'resources/fonts')
    (folder / 'monkey.jungle').write_text('project.manifest = manifest.xml\nproject.typecheck = 3\n'
                                          'project.optimization = 3z\nbase.sourcePath = source\n'
                                          'base.resourcePath = resources\n')
    return folder


def compiled(jobs):
    """(folder, name, device) each, release builds, three at a time."""
    return watch.parallel([lambda j=j: watch.compile('timefirst', j[0], j[1], '-r', '-d', j[2]) for j in jobs])


def simulate(runs, pattern, limit):
    """(file, device, log) each, one after the other in a fresh simulator from the shared queue."""
    script = '''source "$1"; shift
trap sim_release EXIT
sim_acquire || exit 1
trap 'sim_stop; sim_release' EXIT
pattern="$1" limit="$2"
shift 2
while [ $# -gt 0 ]; do
    sim_start || exit 1
    touch "$3.start"
    status=0
    sim_run "$3" "$limit" "$pattern" "$1" "$2" || status=$?
    echo "run $(basename "$3"): $status"
    ciq="$SIM_DIR/tmp/com.garmin.connectiq/GARMIN/APPS/LOGS/CIQ_LOG.YML"
    [ "$ciq" -nt "$3.start" ] && cp "$ciq" "$3.ciq"
    for prf in "${ciq%/*}"/*.PRF; do
        [ "$prf" -nt "$3.start" ] && cp "$prf" "$3.prf"
    done
    shift 3
done'''
    for file, device, log in runs:
        for old in (log, Path(f'{log}.ciq'), Path(f'{log}.prf')):
            old.unlink(missing_ok=True)
    subprocess.run(['bash', '-c', script, 'bash', ROOT / 'tools/sim.sh', pattern, str(limit),
                    *[x for run in runs for x in run]], env=watch.environment(), check=True)


def prepared(log):
    """Stops if a face could not make its bitmaps."""
    failures = re.findall(r'^F;.*$', watch.read(log), re.M)
    if failures:
        sys.exit(f'{len(failures)} times a face could not make its bitmaps, the numbers are worth nothing. See {log}\n'
                 + failures[0])


def table(rows):
    widths = [max(len(row[i]) for row in rows) for i in range(len(rows[0]))]
    for row in rows:
        print('  '.join(c.ljust(w) if i == 0 else c.rjust(w) for i, (c, w) in enumerate(zip(row, widths))))


def measure(devices):
    devices = devices or ['fr965']
    all_versions = versions()
    files = compiled([(program(all_versions, d), 'bench-' + d, d) for d in devices])
    logs = [BENCH / f'time-{d}.log' for d in devices]
    started = time.time()
    simulate(list(zip(files, devices, logs)), '^END$', 120)
    print(f'{time.time() - started:.0f} s in the simulator')
    failed = False
    for device, log in zip(devices, logs):
        text = watch.read(log)
        prepared(log)
        results = {}
        for line in text.splitlines():
            if line.startswith('R;'):
                _, version, scene, count, median, mean, low, high = line.split(';')
                results[version, scene] = (int(count), float(median), float(mean), int(low), int(high))
        if not re.search('^END$', text, re.M):
            print(f'{device}: the run did not finish, see {log}\n{text[-3000:]}\n{watch.read(Path(f"{log}.ciq"))[-3000:]}')
            failed = True
            continue
        print(f'\n{device}, ms: mean / median (min-max, n). Change of the mean. Raw lines: {log}')
        print('\n'.join(line for line in text.splitlines() if line.startswith('R;')))
        for app, part, kind, list_ in APPS:
            old, newer, head = [f'{app} {label}' for label, tag in list_]
            rows = [[app, old.split()[1], newer.split()[1], head.split()[1], f'vs {newer.split()[1]}',
                     f'vs {old.split()[1]}']]
            for scene in dict.fromkeys(s for v, s in results if v == head):
                cell = lambda v: '{2:.1f} / {1:g} ({3}-{4}, {0})'.format(*results[v, scene]) if (v, scene) in results else '-'
                change = lambda v: f'{100 * (results[head, scene][2] / results[v, scene][2] - 1):+.0f} %' \
                    if (v, scene) in results and results[v, scene][2] else '-'
                rows.append([scene, cell(old), cell(newer), cell(head), change(newer), change(old)])
            print()
            table(rows)
    sys.exit(failed)


def prg():
    # Fewer rounds than in the simulator: nothing else runs on the watch, and somebody waits for it.
    file, = compiled([(program(versions(), 'fr965', rounds=3), 'TFBench', 'fr965')])
    (ROOT / 'bin').mkdir(exist_ok=True)
    shutil.copy(file, ROOT / 'bin/TFBench.prg')
    print('bin/TFBench.prg', file.stat().st_size, 'bytes')


def fonts(simulator=False):
    """What the bundled fonts cost: both versions have the same code but for font()."""
    file, = compiled([(program(font_versions(), 'fr965', 'TF Fonts', rounds=3), 'TFFonts', 'fr965')])
    (ROOT / 'bin').mkdir(exist_ok=True)
    shutil.copy(file, ROOT / 'bin/TFFonts.prg')
    print('bin/TFFonts.prg', file.stat().st_size, 'bytes')
    if simulator:
        log = BENCH / 'fonts.log'
        simulate([(file, 'fr965', log)], '^END$', 120)
        prepared(log)
        print('version; scene; n; median; mean; min; max')
        print('\n'.join(line[2:] for line in watch.read(log).splitlines() if line.startswith('R;')))
        if not re.search('^END$', watch.read(log), re.M):
            sys.exit(f'The run did not finish, see {log}\n' + watch.read(Path(f'{log}.ciq'))[-3000:])


def faces():
    """The faces as they are, so that a profile from the watch is that of daily use. Own ids and names: they are put
    beside the faces from the store."""
    builds = []
    for app, part, kind, list_ in APPS:
        name, file = f'{app} Test', f'{app}Test'
        folder = extract(part, app, 'test', None)
        manifest_file = folder / 'manifest.xml'
        manifest_file.write_text(re.sub(r' id="[0-9A-F]{32}"', f' id="{app_id(name)}"', manifest_file.read_text(),
                                        count=1))
        strings = folder / 'resources/strings/strings.xml'
        strings.write_text(re.sub(r'(<string id="AppName">)[^<]*', r'\g<1>' + name, strings.read_text()))
        builds.append((folder, file))
    files = watch.parallel([lambda f=f, n=n: watch.compile('timefirst', f, n, '-k', '-d', 'fr965') for f, n in builds])
    (ROOT / 'bin').mkdir(exist_ok=True)
    for (folder, name), file in zip(builds, files):
        for part in (f'{name}.prg', f'{name}.prg.debug.xml'):
            shutil.copy(file.parent / part, ROOT / 'bin' / part)
            print('bin/' + part)
        # The report looks up names in them.
        kept = ROOT / 'bin' / f'{name}.source'
        shutil.rmtree(kept, ignore_errors=True)
        kept.mkdir()
        for source in watch.sources(folder, 'fr965'):
            shutil.copy(source, kept)


def debug_of(recorded):
    """The debug file of a profile: the watch names it after its program. Beside the profile, if it was put away with
    its build, else in bin."""
    for folder in (recorded.parent, ROOT / 'bin'):
        for name in ('TFProf', 'TFTest', 'PilotTest'):
            file = folder / f'{name}.prg.debug.xml'
            if recorded.name.lower().startswith(name.lower()) and file.exists():
                return file
    # A renamed profile.
    beside = recorded.parent / 'TFProf.prg.debug.xml'
    return beside if beside.exists() else ROOT / 'bin/TFProf.prg.debug.xml'


def profile(recorded=None):
    """Builds and runs the profiler build, or reads a profile that the watch has written."""
    debug = ROOT / 'bin/TFProf.prg.debug.xml'
    if recorded is None:
        head = [v for v in versions() if v[2] == 'NOW']
        folder = program(head, 'fr965', 'TF Prof', True, 1)
        file, = watch.parallel([lambda: watch.compile('timefirst', folder, 'TFProf', '-k', '-d', 'fr965')])
        (ROOT / 'bin').mkdir(exist_ok=True)
        # The debug file belongs to exactly this build: a profile of an older one cannot be read with it.
        for name in ('TFProf.prg', 'TFProf.prg.debug.xml'):
            shutil.copy(file.parent / name, ROOT / 'bin' / name)
            print('bin/' + name)
        # The report looks up names in it, and the temporary folder may be gone by then.
        shutil.rmtree(ROOT / 'bin/TFProf.source', ignore_errors=True)
        shutil.copytree(folder / 'source', ROOT / 'bin/TFProf.source')
        log = BENCH / 'profile.log'
        simulate([(ROOT / 'bin/TFProf.prg', 'fr965', log)], '^END$', 120)
        prepared(log)
        recorded = Path(f'{log}.prf')
        if not recorded.exists():
            sys.exit('The simulator wrote no profile: ' + watch.read(log))
    report(Path(recorded), debug_of(Path(recorded)))


def records(file):
    """A .PRF is a row of messages, each its length and then protobuf varints: 1 the time, 2 what is called,
    3 the kind (1 an API function in native code, 2 a function in Monkey C, 3 the return), 4 where it is called from.
    The first one is a header with the ticks per second as 3. Read off the SDK 9.2.0 simulator, not documented."""
    data = file.read_bytes()
    at = 0

    def number():
        nonlocal at
        value = shift = 0
        while True:
            byte = data[at]
            at += 1
            value |= (byte & 0x7f) << shift
            shift += 7
            if byte < 128:
                return value

    while at < len(data):
        end = number() + at
        fields = {}
        while at < end:
            key = number()
            if key & 7:
                sys.exit(f'Not the profile format that is known: {file}')
            fields[key >> 3] = number()
        if at != end or sorted(fields) != [1, 2, 3, 4]:
            sys.exit(f'Not the profile format that is known: {file}')
        yield fields[1], fields[2], fields[3], fields[4]


def symbols(debug):
    """Where each piece of code is: pc, path of the class, function, source file, line. Sorted by pc."""
    entries = re.findall(r'<entry filename="([^"]*)" id="\d+" lineNum="(\d+)" parent="([^"]*)" pc="(\d+)" '
                         r'symbol="([^"]*)"', debug.read_text())
    return sorted((int(pc), parent, name.replace('&lt;', '<').replace('&gt;', '>'), file, int(line))
                  for file, line, parent, pc, name in entries)


def report(recorded, debug):
    app = symbols(debug)
    # A real face has no version module that says which one it is: the name of its debug file does.
    real = re.match(r'(TF|Pilot)Test\.', debug.name)
    real = real[1] if real else None
    tables = {}
    # The app's code is at 0x1.......; everything else is Garmin's and has only an address.
    ours = lambda pc: pc >> 28 == 1

    messages = records(recorded)
    ticks = next(messages)[2]
    # Records of another run may stand before or after: the longest stretch in which the time only goes up counts.
    runs = [[]]
    for event in messages:
        if runs[-1] and event[0] < runs[-1][-1][0]:
            runs.append([])
        runs[-1].append(event)
    events = max(runs, key=len)

    # What is Garmin's gets its name from where it is called: the one call that stands on (nearly) all those lines.
    sources, lines = {}, collections.defaultdict(collections.Counter)
    for when, target, kind, caller in events:
        if kind != 3 and not ours(target) and ours(caller):
            i = bisect.bisect_right(app, caller, key=lambda e: e[0]) - 1
            if i >= 0:
                lines[target][app[i][3], app[i][4]] += 1
    natives = {}
    for target, calls in lines.items():
        names = collections.Counter()
        for (file, line), count in calls.items():
            if file not in sources:
                sources[file] = watch.read(debug.parent / debug.name.replace('.prg.debug.xml', '.source')
                                           / Path(file).name).split('\n')
            text = sources[file][line - 1] if line <= len(sources[file]) else ''
            for name in set(re.findall(r'([A-Za-z_]\w*)\s*\(', text)) - {'if', 'for', 'while', 'switch', 'catch'}:
                names[name] += count
        best = [n for n, count in names.items() if count >= .9 * sum(calls.values())]
        natives[target] = best[0] if len(best) == 1 else \
            f'0x{target:x} (' + '|'.join(sorted(names, key=lambda n: (-names[n], n))[:3]) + ')'

    def name(target):
        if not ours(target):
            return natives.get(target, f'0x{target:x}') + ' *'
        # The first piece of code at or after its start says which class it belongs to.
        i = bisect.bisect_left(app, target, key=lambda e: e[0])
        if i == len(app):
            return f'0x{target:x}'
        # A private function's name comes as <path<>name>.
        return app[i][1].split('/')[-1] + '.' + re.sub(r'^<.*<>(\w+)>$', r'\1', app[i][2])

    # The function, the face it runs for, when it began, the time of what it called.
    stack = []
    # How long each call from outside took, by name.
    roots = collections.defaultdict(list)
    for when, target, kind, caller in events:
        if kind != 3:
            face = stack[-1][1] if stack else real
            if ours(target):
                # The first piece of code at or after its start says in which module it is.
                i = bisect.bisect_left(app, target, key=lambda e: e[0])
                # HEAD: a profile from before the copy of the working tree.
                module = re.match(r'globals/(TF|Pilot)_(?:NOW|HEAD)\b', app[i][1]) if i < len(app) else None
                face = module[1] if module else face
            stack.append([target, face, when, 0])
        elif stack:
            called, face, began, inside = stack.pop()
            took = when - began
            if stack:
                stack[-1][3] += took
            else:
                roots[name(called)].append(1000 * took / ticks)
            if face:
                row = tables.setdefault(face, {}).setdefault(name(called), [0, 0, 0])
                row[0] += 1
                row[1] += took
                row[2] += took - inside
    BENCH.mkdir(parents=True, exist_ok=True)
    rows = [['called from outside', 'calls', 'min ms', 'median ms', 'max ms']]
    for function, times in sorted(roots.items()):
        rows.append([function, str(len(times)), f'{min(times):.1f}', f'{statistics.median(times):.1f}',
                     f'{max(times):.1f}'])
    print()
    table(rows)
    full = BENCH / 'profile.txt'
    with full.open('w') as out:
        for face, functions in tables.items():
            rows = [['function', 'calls', 'total ms', 'own ms', 'average ms']]
            for function, (calls, total, own) in sorted(functions.items(), key=lambda f: -f[1][2]):
                rows.append([function, str(calls), f'{1000 * total / ticks:.1f}', f'{1000 * own / ticks:.1f}',
                             f'{1000 * total / ticks / calls:.3f}'])
            out.write(f'{face}\n' + ''.join('\t'.join(row) + '\n' for row in rows))
            print(f'\n{face}: the 30 with most own time of {len(rows) - 1}. * Garmin\'s, not the app\'s code')
            table(rows[:31])
    print(f'\nAll of them: {full}. Profiler times, not comparable with those of "time".')


def instrumented(source, name, device, extra, changes, inside):
    """A copy of one version's real watch face with code around its onUpdate. changes: (file, old, new, needed)."""
    folder = BENCH / 'face' / name
    shutil.rmtree(folder, ignore_errors=True)
    shutil.copytree(source, folder, ignore=shutil.ignore_patterns('docs', 'tools'))
    file = folder / 'manifest.xml'
    file.write_text(re.sub(r' id="[0-9A-F]{32}"', f' id="{app_id(name)}"', file.read_text(), count=1))
    for pattern, old, new, needed in changes:
        found = False
        for file in folder.glob(pattern):
            if 'Tests' not in file.name:
                text = file.read_text()
                found |= old in text
                file.write_text(text.replace(old, new))
        if needed and not found:
            sys.exit(f'Not in {source.name}: {old}')
    file = folder / 'source/FaceView.mc'
    signature = '    function onUpdate(screen as Dc) as Void {'
    file.write_text(replace(file.read_text(), signature,
                            f'{signature}\n{inside}\n    }}\n\n' + signature.replace('onUpdate', 'benchUpdate'), file))
    text = file.read_text()
    file.write_text(replace(text, '// Works without them.', 'benchFailed(e);', file))
    failed = 'function benchFailed(e as Exception) as Void {\n    System.println("F;" + e.getErrorMessage());\n}\n'
    (folder / 'source/BenchExtra.mc').write_text('import Toybox.Lang;\nimport Toybox.System;\n\n' + failed + extra)
    return folder, name, device


def memory():
    extra = '''var benchDraws as Number = 0;
var benchPeak as Number = 0;
var benchPreview as Boolean = false;

function benchSample() as Void {
    var used = System.getSystemStats().usedMemory;
    if (used > benchPeak) {
        benchPeak = used;
    }
}

function benchPrint(what as String) as Void {
    var stats = System.getSystemStats();
    System.println("M;" + what + ";" + stats.usedMemory + ";" + stats.totalMemory + ";" + benchPeak);
}
'''
    # The preview is as in the settings: the face is hidden and a second one is drawn.
    inside = '''        if (benchPreview) {
            benchUpdate(screen);
            benchSample();
            return;
        }
        benchDraws++;
        if (benchDraws == 8) {
            onHide();
            benchPreview = true;
            benchPeak = 0;
            var preview = new PreviewView(ACCENT);
            preview.onShow();
            preview.onUpdate(screen);
            benchSample();
            benchPrint("preview");
            preview.onHide();
            System.println("END");
            return;
        }
        benchUpdate(screen);
        benchSample();
        if (benchDraws == 1 || benchDraws == 3 || benchDraws == 7) {
            benchPrint(benchDraws.toString());
        }'''
    changes = [('source/FaceView.mc', 'load();', 'load(); benchSample();', True),
               ('source/FaceView.mc', 'prepare();\n', 'prepare(); benchSample();\n', False)]
    cases = [(app, label, device, source) for app, column, label, kind, source in versions()
             for device in ['fr965', 'fenix7'] if device == 'fr965' or label == 'NOW']
    builds = [instrumented(source, f'mem-{app}-{label}-{device}', device, extra, changes, inside)
              for app, label, device, source in cases]
    files = compiled(builds)
    plain = compiled([(source, f'size-{app}-{label}-{device}', device) for app, label, device, source in cases])
    logs = [BENCH / f'memory-{app}-{label}-{device}.log' for app, label, device, source in cases]
    simulate([(f, c[2], log) for f, c, log in zip(files, cases, logs)], '^END\\|Error', 30)
    rows = [['face', 'draw 1', 'draw 3', 'draw 7', 'peak', 'preview', 'preview peak', 'total', '.prg bytes']]
    for (app, label, device, source), log, file in zip(cases, logs, plain):
        prepared(log)
        values = {line.split(';')[1]: line.split(';')[2:] for line in watch.read(log).splitlines()
                  if line.startswith('M;')}
        get = lambda what, i: values[what][i] if what in values else '?'
        rows.append([f'{app} {label} {device}', get('1', 0), get('3', 0), get('7', 0), get('7', 2), get('preview', 0),
                     get('preview', 2), get('7', 1), str(file.stat().st_size)])
        if len(values) < 4:
            print(f'{log}:\n{watch.read(log)[-2000:]}')
    print('\nBytes of memory in use (without the graphics pool, so without the bitmaps). .prg: release build.')
    table(rows)


def budget():
    extra = '''var benchDraws as Number = 0;

// Until the watchdog stops it: the last number is what was left.
function benchSpin() as Void {
    var n = 0;
    // The compiler refuses while (true) without a way out.
    while (n >= 0) {
        n++;
        if (n % 100 == 0) {
            System.println("B;" + n);
        }
    }
}
'''
    fixed = [('source*/*.mc', 'Time.now()', f'({MOMENT} as Moment)', True),
             ('source*/*.mc', 'System.getClockTime()', f'Gregorian.info({MOMENT} as Moment, Time.FORMAT_SHORT)', True),
             ('source/FaceView.mc', 'System.getTimer()', '0', False),
             # An import that the replacements need in every file they touch.
             ('source*/*.mc', 'import Toybox.Lang;\n',
              'import Toybox.Lang;\nimport Toybox.Time;\nimport Toybox.Time.Gregorian;\n', True)]
    asleep = [('source*/*.mc', '_asleep = false;', '_asleep = true;', True),
              ('source*/*.mc', '_asleep as Boolean = false', '_asleep as Boolean = true', True)]
    normal = '''        benchDraws++;
        if (benchDraws == 3) {
            %s
            benchSpin();
        }
        benchUpdate(screen);'''
    cases = {
        # Nothing drawn: the whole budget.
        'empty': ([], normal % ''),
        # The watch calls onShow by itself, so the redraw before does that and only the next one is counted.
        'return': ([], '''        benchDraws++;
        if (benchDraws == 2) {
            onHide();
            onShow();
            return;
        }
        benchUpdate(screen);
        if (benchDraws == 3) {
            benchSpin();
        }'''),
        'aod': (asleep, normal % 'benchUpdate(screen);'),
    }
    heads = [(app, kind, source) for app, column, label, kind, source in versions() if label == 'NOW']
    builds, keys = [], []
    for device in BUDGET_DEVICES:
        for app, kind, source in heads:
            for case, (changes, inside) in cases.items():
                if case == 'aod':
                    # All data, or the whole dial: another default.
                    index, value = (5, '2') if app == 'TF' else (11, '1')
                    changes = changes + [default(source / 'source' / f'{kind}.mc', kind, index, value)]
                keys.append((device, app, case))
                builds.append(instrumented(source, f'budget-{app}-{case}-{device}', device, extra, fixed + changes,
                                           inside))
    files = compiled(builds)
    # The first return three times, to see whether one run says it all.
    again = keys.index((BUDGET_DEVICES[0], 'TF', 'return'))
    order = list(range(len(files))) + [again, again]
    logs = [BENCH / f'budget-{i}.log' for i in range(len(order))]
    simulate([(files[n], keys[n][0], log) for n, log in zip(order, logs)], 'Watchdog\\|Error', 30)
    rest = {}
    for n, log in zip(order, logs):
        prepared(log)
        text = watch.read(log)
        numbers = re.findall(r'^B;(\d+)$', text, re.M)
        if not numbers or 'Watchdog' not in text + watch.read(Path(f'{log}.ciq')):
            print(f'{keys[n]}: no watchdog stop, see {log}\n{text[-1500:]}')
            continue
        rest.setdefault(keys[n], []).append(int(numbers[-1]))
    print('\nIterations left when the watchdog stopped each run:')
    for key, values in rest.items():
        print(' ', *key, *values)
    same = rest.get(keys[again], [])
    if len(same) == 3:
        spread = 100 * (max(same) - min(same)) / max(same)
        print(f'Same case three times: {same}, {spread:.1f} % apart' + ('' if spread <= 1 else ': NOT deterministic'))
    rows = [['device and app', 'first redraw after return', 'always-on redraw, all data']]
    for device in BUDGET_DEVICES:
        for app, kind, source in heads:
            full = rest.get((device, app, 'empty'))
            used = lambda case: f'{100 * (1 - rest[device, app, case][0] / full[0]):.0f} %' \
                if full and (device, app, case) in rest else '?'
            rows.append([f'{device} {app}', used('return'), used('aod')])
    print('\nShare of the watchdog used (NOW). MIP has no dim face, there it is the full face of the sleeping watch.')
    table(rows)


def default(file, kind, index, value):
    """The change that gives a setting another default."""
    text = file.read_text()
    old = 'const DEFAULTS = [' + text.split('const DEFAULTS = [', 1)[1].split(']', 1)[0] + ']'
    values = old[len('const DEFAULTS = ['):-1].split(',')
    values[index] = value
    return (f'source/{kind}.mc', old, 'const DEFAULTS = [' + ','.join(values) + ']', True)


if __name__ == '__main__':
    command, *rest = sys.argv[1:] or ['']
    if command == 'time':
        measure(rest)
    elif command == 'prg' and not rest:
        prg()
    elif command == 'fonts' and rest in ([], ['time']):
        fonts(bool(rest))
    elif command == 'faces' and not rest:
        faces()
    elif command == 'profile' and len(rest) < 2:
        profile(*rest)
    elif command == 'memory' and not rest:
        memory()
    elif command == 'budget' and not rest:
        budget()
    else:
        sys.exit(__doc__)
