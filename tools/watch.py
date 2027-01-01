#!/usr/bin/env python3
"""Builds, tests and shows the faces, "timefirst" and "pilot". Without a name: both.

tools/watch.py build [app] [device ...]     strict builds, fr965 also as bin/<name>.prg
tools/watch.py package [app]                store and beta package for all watches
tools/watch.py test [app] [device ...]      unit tests in the simulator
tools/watch.py check [app]                  finds what the code uses and one of its watches does not have, build, package
                                            and test do this first
tools/watch.py show app device [option]     the face in a fresh simulator, for 5 minutes
    4=0xE8F53C                        another default for a setting, its number as in the app's file
    time=2026-03-28T10:08             a fixed time
    asleep                            as it looks while asleep
    lang=7                            language of the watch, as in simulator.ini (0 English, 7 German)
    'from=>to'                        any other change in the code of the test copy
tools/watch.py stop                         closes the simulator of show
tools/watch.py compare a b l,t,r,b          how two screenshots differ within a frame

The simulators of the Mac are shared: test and show wait for their turn in the queue of tools/sim.sh.
"""
import hashlib, json, os, re, shutil, signal, struct, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# The folder of each app and its name. The keys have the names from before the first release.
APPS = {'timefirst': 'TimeFirst', 'pilot': 'TimeFirstPilot'}
KEYS = {'timefirst': 'FacePlateDeveloperKey.der', 'pilot': 'PilotPlateDeveloperKey.der'}
GARMIN = Path.home() / 'Library/Application Support/Garmin/ConnectIQ'
SDK = Path((GARMIN / 'current-sdk.cfg').read_text().strip()) / 'bin'
WORK = Path(tempfile.gettempdir()) / 'timefirst'
# The process id of show.sh, which owns the shown simulator.
STATE = WORK / 'pid'
LIMIT = 300


def sources(folder, device):
    """The source files the jungle picks for this device, without the tests."""
    family = json.loads((GARMIN / 'Devices' / device / 'compiler.json').read_text())['deviceFamily']
    paths = dict(re.findall(r'^(\S+)\.sourcePath = (\S+)', (folder / 'monkey.jungle').read_text(), re.M))
    return [f for path in paths.get(device, paths.get(family, paths['base'])).split(';')
            for f in sorted((folder / path).glob('*.mc')) if 'Tests' not in f.name]


def names(code):
    """Garmin's names can be anything after a dot, and what stands alone and is not declared here."""
    alone = set(re.findall(r'(?<![.:\w])[A-Za-z]\w*', code))
    own = set(re.findall(r'\b(?:function|var|const|class|module|enum)\s+(\w+)|(\w+)\s+as\b', code))
    return set(re.findall(r'\.\s*([A-Za-z]\w*)', code)) | alone - {n for pair in own for n in pair}


def missing(folder):
    """The compiler accepts what a watch does not have, and the app then crashes there. Compares the names in the code
    with Garmin's list of each watch. A name is fine if the code asks for it ("has :name"), or for another one in the
    same line. It cannot see whether every use of the name is behind that question: that is for the unit tests."""
    devices = re.findall(r'<iq:product id="(\w+)"', (folder / 'manifest.xml').read_text())
    known = {}
    for file in (GARMIN / 'Devices').glob('*/*.api.debug.xml'):
        table = file.read_text().split('<symbolTable>')[1].split('</symbolTable>')[0]
        known[file.parent.name] = set(re.findall(r' symbol="(\w+)"', table))
    garmin = set().union(*known.values())
    code, found = {}, {}
    for device in devices:
        files = tuple(sources(folder, device))
        if files not in code:
            text = '\n'.join(f.read_text() for f in files)
            # Without texts and comments.
            text = re.sub(r'"(?:\\.|[^"\\\n])*"|//[^\n]*|/\*.*?\*/', '""', text, flags=re.S)
            # Canvas.mc passes the calls of a face on: what counts is whether the face makes them.
            text = re.sub(r'(function (\w+)\([^{]*\{\s*(?:return )?)_dc\.\2\(', r'\1(', text)
            asked = set(re.findall(r'\bhas\s*:(\w+)', text))
            code[files] = names('\n'.join(l for l in text.split('\n') if not re.search(r'\bhas\s*:', l))) & garmin - asked
        for name in code[files] - known[device]:
            found.setdefault(name, []).append(device)
    return found


def check(apps):
    failed = False
    for app in apps:
        for name, devices in sorted(missing(ROOT / app).items()):
            failed = True
            print(f'{APPS[app]}: {name} does not exist on {", ".join(devices)}. Ask with "has :{name}" first.')
    if failed:
        sys.exit(1)


def flat(app, copy, root=ROOT):
    """A copy of an app that needs nothing outside: with the shared files where they were before the two apps had one
    repository, so that old and new versions look the same."""
    shutil.rmtree(copy, ignore_errors=True)
    shutil.copytree(root / app, copy, ignore=shutil.ignore_patterns('bin', 'docs'))
    shutil.copytree(root / 'shared', copy, dirs_exist_ok=True)
    for jungle in copy.glob('*.jungle'):
        jungle.write_text(jungle.read_text().replace('../shared/source;', '').replace('../shared/', ''))
    return copy


def compile(app, source, name, *options, jungle='monkey.jungle'):
    """Every build has its own folder: monkeyc writes gen and mir next to its output."""
    out = WORK / 'out' / (APPS[app] + '-' + name)
    shutil.rmtree(out, ignore_errors=True)
    (out / 'tmp').mkdir(parents=True)
    file = out / (name + ('.iq' if '-e' in options else '.prg'))
    run = subprocess.run([SDK / 'monkeyc', '-w', '-f', source / jungle, '-o', file, '-y',
                          Path.home() / '.garmin-keys' / KEYS[app], *options],
                         capture_output=True, text=True, env={**os.environ, 'JAVA_TOOL_OPTIONS': f'-Djava.io.tmpdir={out}/tmp'})
    # The launcher icon is scaled for some watches, and not packed as PNG where that is not supported. Both is fine.
    lines = [l for l in (run.stdout + run.stderr).splitlines()
             if re.search('ERROR|WARNING', l) and not re.search("launcher icon|Packing format 'png'", l)]
    print(APPS[app], name, 'failed' if run.returncode else 'ok', *lines, sep='\n  ' if lines else ' ')
    return None if run.returncode else file


def parallel(jobs):
    """Three at a time, more need too much memory."""
    with ThreadPoolExecutor(3) as pool:
        files = list(pool.map(lambda job: job(), jobs))
    if None in files:
        sys.exit(1)
    return files


def build(apps, devices):
    jobs = [(app, d) for app in apps for d in devices or ['fr965']]
    files = parallel([lambda a=a, d=d: compile(a, ROOT / a, d, '-r', '-d', d) for a, d in jobs])
    (ROOT / 'bin').mkdir(exist_ok=True)
    for (app, device), file in zip(jobs, files):
        if device == 'fr965':
            shutil.copy(file, ROOT / 'bin' / (APPS[app] + '.prg'))


def package(apps):
    # One app after the other: four at once need too much memory.
    for app in apps:
        name = APPS[app]
        files = parallel([lambda: compile(app, ROOT / app, name, '-e', '-r'),
                          lambda: compile(app, ROOT / app, name + '-beta', '-e', '-r', jungle='monkey.beta.jungle')])
        (ROOT / 'bin').mkdir(exist_ok=True)
        for file in files:
            shutil.copy(file, ROOT / 'bin' / file.name)


def variant(app, device, options):
    """A copy of the project with other defaults and its own app id, so nothing stored gets in the way."""
    name = device + '-' + hashlib.md5(' '.join(options).encode()).hexdigest()[:6]
    copy = flat(app, WORK / 'copy' / (APPS[app] + '-' + name))
    manifest = copy / 'manifest.xml'
    app_id = hashlib.md5((APPS[app] + name).encode()).hexdigest().upper()
    manifest.write_text(re.sub(r' id="[0-9A-F]{32}"', f' id="{app_id}"', manifest.read_text(), count=1))
    changes = []
    for option in options:
        if '=>' in option:
            changes.append(option.split('=>', 1))
        elif option.startswith('time='):
            y, mo, d, h, mi = map(int, re.split('[-T:]', option[5:]))
            moment = f'Gregorian.moment({{:year => {y}, :month => {mo}, :day => {d}, :hour => {h}, :minute => {mi}}})' \
                     f'.subtract(new Time.Duration(System.getClockTime().timeZoneOffset)) as Moment'
            changes += [('Time.now()', f'({moment})'),
                        ('System.getClockTime();', f'Gregorian.info(({moment}), Time.FORMAT_SHORT);')]
        elif option == 'asleep':
            changes += [('_asleep = false;', '_asleep = true;'), ('_asleep as Boolean = false', '_asleep as Boolean = true')]
        else:
            index, value = option.split('=')
            file = copy / 'source' / (APPS[app] + 'App.mc')
            text = file.read_text()
            head, rest = text.split('const DEFAULTS = [', 1)
            values, tail = rest.split(']', 1)
            values = values.split(',')
            values[int(index)] = value
            file.write_text(head + 'const DEFAULTS = [' + ','.join(values) + ']' + tail)
    # Tells show() that the face is running.
    changes.append(('return [new FaceView(), new FaceDelegate()];',
                    'System.println("RUNNING"); return [new FaceView(), new FaceDelegate()];'))
    files = [f for f in copy.glob('source*/*.mc') if 'Tests' not in f.name]
    for old, new in changes:
        if not any(old in f.read_text() for f in files):
            sys.exit('Not in the code: ' + old)
        for f in files:
            f.write_text(f.read_text().replace(old, new))
    return compile(app, copy, name, '-d', device)


def wait(until, seconds):
    end = time.time() + seconds
    while not until():
        if time.time() > end:
            return False
        time.sleep(.2)
    return True


def read(file):
    return file.read_text() if file.exists() else ''


def environment():
    return {**os.environ, 'SDK': str(SDK.parent)}


def stop():
    """Ends show.sh, which closes its simulator and gives the place back."""
    pid = read(STATE)
    showing = lambda: 'show.sh' in subprocess.run(['ps', '-o', 'command=', '-p', pid], capture_output=True, text=True).stdout
    if pid and showing():
        os.kill(int(pid), signal.SIGTERM)
        wait(lambda: not showing(), 20)
    STATE.unlink(missing_ok=True)


def start(file, device, lang=None):
    """Always a fresh simulator, a used one keeps showing the old build. Returns its process id."""
    stop()
    (WORK / 'log').unlink(missing_ok=True)
    env = environment()
    if lang is not None:
        env['SIM_SETTINGS'] = 'Language=' + lang
    run = subprocess.Popen([ROOT / 'tools/show.sh', WORK / 'log', str(LIMIT), file, device], env=env, text=True,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True)
    STATE.write_text(str(run.pid))
    try:
        for line in run.stdout:
            if line.startswith('pid '):
                return line.split()[1]
            # Who has the simulator, while we wait.
            print(line, end='', file=sys.stderr, flush=True)
    except BaseException:
        run.terminate()
        raise
    sys.exit('The simulator does not start. Is a big build running?')


def show(app, device, options, lang=None):
    """Builds the copy and waits until it runs. Returns the process id of the simulator."""
    file = variant(app, device, options)
    if file is None:
        sys.exit(1)
    for attempt in range(2):
        pid = start(file, device, lang)
        # Sometimes the simulator misses the first load.
        if wait(lambda: 'RUNNING' in read(WORK / 'log'), 10):
            return pid
    log = read(WORK / 'log')
    stop()
    sys.exit('The face does not start: ' + log)


def test(apps, devices):
    devices = devices or ['fr965']
    files = parallel([lambda a=a, d=d: compile(a, ROOT / a, 'test-' + d, '-t', '-d', d) for a in apps for d in devices])
    # Each app in a simulator of its own, at the same time if the queue has two places.
    with ThreadPoolExecutor(2) as pool:
        passed = list(pool.map(lambda i: run_tests(apps[i], devices, files[i * len(devices):][:len(devices)]),
                               range(len(apps))))
    sys.exit(not all(passed))


def run_tests(app, devices, files):
    logs = [file.parent / 'log' for file in files]
    # One place for all devices, a fresh simulator for each.
    script = '''source "$1"; shift
trap sim_release EXIT
sim_acquire || exit 1
trap 'sim_stop; sim_release' EXIT
while [ $# -gt 0 ]; do
    sim_start || exit 1
    sim_run "$1" 40 '^PASSED (\\|^FAILED (' "$2" "$3" -t
    shift 3
done'''
    runs = [x for run in zip(logs, files, devices) for x in run]
    subprocess.run(['bash', '-c', script, 'bash', ROOT / 'tools/sim.sh', *runs], env=environment())
    passed = True
    for device, file in zip(devices, logs):
        log = read(file)
        ok = 'PASSED' in log and 'FAILED' not in log and 'ERROR' not in log
        passed &= ok
        print(APPS[app], device, *re.findall('Ran .*|PASSED.*|FAILED.*', log)) if ok else print(APPS[app], device, log)
    return passed


def compare(a, b, frame):
    """The simulator is captured from outside, sips turns any picture into plain pixels."""
    def load(path):
        with tempfile.TemporaryDirectory() as folder:
            subprocess.run(['sips', '-s', 'format', 'bmp', path, '--out', folder + '/x.bmp'], capture_output=True, check=True)
            data = Path(folder + '/x.bmp').read_bytes()
        width, height = struct.unpack('<ii', data[18:26])
        size = struct.unpack('<H', data[28:30])[0] // 8
        start, row = struct.unpack('<I', data[10:14])[0], (width * size + 3) // 4 * 4
        return lambda x, y: data[start + (height - 1 - y if height > 0 else y) * row + x * size:][:3]
    one, two = load(a), load(b)
    left, top, right, bottom = map(int, frame.split(','))
    spots = [(x, y, d) for y in range(top, bottom) for x in range(left, right)
             if (d := max(abs(p - q) for p, q in zip(one(x, y), two(x, y)))) > 0]
    print('the same' if not spots else f'{len(spots)} pixels differ, by up to {max(s[2] for s in spots)}, between '
          f'{min(s[0] for s in spots)},{min(s[1] for s in spots)} and {max(s[0] for s in spots)},{max(s[1] for s in spots)}')


if __name__ == '__main__':
    command, *rest = sys.argv[1:] or ['']
    apps = [rest.pop(0)] if rest and rest[0] in APPS else list(APPS)
    if command in ('build', 'package', 'test') or command == 'check' and not rest:
        check(apps)
    if command == 'check' and not rest:
        print('Every watch has what the code uses.')
    elif command == 'build':
        build(apps, rest)
    elif command == 'package' and not rest:
        package(apps)
    elif command == 'test':
        test(apps, rest)
    elif command == 'show' and len(apps) == 1 and rest:
        lang = next((o[5:] for o in rest[1:] if o.startswith('lang=')), None)
        pid = show(apps[0], rest[0], [o for o in rest[1:] if not o.startswith('lang=')], lang)
        time.sleep(1.5)
        print(read(WORK / 'log').strip())
        print(f'Simulator process {pid}, until `tools/watch.py stop`, at most {LIMIT // 60} minutes.')
    elif command == 'stop':
        stop()
    elif command == 'compare' and len(rest) == 3:
        compare(*rest)
    else:
        sys.exit(__doc__)
