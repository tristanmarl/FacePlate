#!/usr/bin/env python3
"""Builds, tests and shows the face. The same file in TimeFirst and TimeFirst Pilot.

tools/watch.py build [device ...]     strict builds, fr965 also as bin/<name>.prg
tools/watch.py package                store and beta package for all watches
tools/watch.py test [device ...]      unit tests in the simulator
tools/watch.py show device [option]   the face in a fresh simulator, for 5 minutes
    4=0xE8F53C                        another default for a setting, its number as in the app's file
    time=2026-03-28T10:08             a fixed time
    asleep                            as it looks while asleep
    lang=7                            language of the watch, as in simulator.ini (0 English, 7 German)
    'from=>to'                        any other change in the code of the test copy
tools/watch.py stop                   closes the simulator of show
tools/watch.py compare a b l,t,r,b    how two screenshots differ within a frame

The simulators of the Mac are shared: test and show wait for their turn in the queue of tools/sim.sh.
"""
import hashlib, os, re, shutil, signal, struct, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PILOT = (ROOT / 'source/TimeFirstPilotApp.mc').exists()
NAME = 'TimeFirstPilot' if PILOT else 'TimeFirst'
KEY = Path.home() / '.garmin-keys' / ('PilotPlateDeveloperKey.der' if PILOT else 'FacePlateDeveloperKey.der')
SIBLING = ROOT.parent / ('FacePlate' if PILOT else 'PilotPlate')
SHARED = ['source/DataFace.mc', 'source/Settings.mc', 'source/SharedTests.mc', 'source-full/Canvas.mc',
          'source-scaled/Canvas.mc', 'source-amoled/Look.mc', 'source-mip/Look.mc', 'monkey.jungle',
          'monkey.beta.jungle', 'tools/watch.py', 'tools/sim.sh', 'tools/show.sh',
          'tools/pictures.py', 'tools/pictures.swift', 'tools/burnin.sh']
GARMIN = Path.home() / 'Library/Application Support/Garmin/ConnectIQ'
SDK = Path((GARMIN / 'current-sdk.cfg').read_text().strip()) / 'bin'
WORK = Path(tempfile.gettempdir()) / 'timefirst'
# The process id of show.sh, which owns the shown simulator.
STATE = WORK / 'pid'
LIMIT = 300


def check():
    """A change of a shared file has to be copied to the other face."""
    differ = [f for f in SHARED if SIBLING.exists() and (ROOT / f).read_bytes() != (SIBLING / f).read_bytes()]
    if differ:
        sys.exit('Not the same in ' + SIBLING.name + ': ' + ', '.join(differ))


def compile(source, name, *options, jungle='monkey.jungle'):
    """Every build has its own folder: monkeyc writes gen and mir next to its output."""
    out = WORK / 'out' / (NAME + '-' + name)
    shutil.rmtree(out, ignore_errors=True)
    (out / 'tmp').mkdir(parents=True)
    file = out / (name + ('.iq' if '-e' in options else '.prg'))
    run = subprocess.run([SDK / 'monkeyc', '-w', '-f', source / jungle, '-o', file, '-y', KEY, *options],
                         capture_output=True, text=True, env={**os.environ, 'JAVA_TOOL_OPTIONS': f'-Djava.io.tmpdir={out}/tmp'})
    # The launcher icon is scaled for some watches, and not packed as PNG where that is not supported. Both is fine.
    lines = [l for l in (run.stdout + run.stderr).splitlines()
             if re.search('ERROR|WARNING', l) and not re.search("launcher icon|Packing format 'png'", l)]
    print(name, 'failed' if run.returncode else 'ok', *lines, sep='\n  ' if lines else ' ')
    return None if run.returncode else file


def parallel(jobs):
    """Three at a time, more need too much memory."""
    with ThreadPoolExecutor(3) as pool:
        files = list(pool.map(lambda job: job(), jobs))
    if None in files:
        sys.exit(1)
    return files


def build(devices):
    files = parallel([lambda d=d: compile(ROOT, d, '-r', '-d', d) for d in devices or ['fr965']])
    (ROOT / 'bin').mkdir(exist_ok=True)
    for file in files:
        if file.stem == 'fr965':
            shutil.copy(file, ROOT / 'bin' / (NAME + '.prg'))


def package():
    files = parallel([lambda: compile(ROOT, NAME, '-e', '-r'),
                      lambda: compile(ROOT, NAME + '-beta', '-e', '-r', jungle='monkey.beta.jungle')])
    (ROOT / 'bin').mkdir(exist_ok=True)
    for file in files:
        shutil.copy(file, ROOT / 'bin' / file.name)


def variant(device, options):
    """A copy of the project with other defaults and its own app id, so nothing stored gets in the way."""
    name = device + '-' + hashlib.md5(' '.join(options).encode()).hexdigest()[:6]
    copy = WORK / 'copy' / (NAME + '-' + name)
    shutil.rmtree(copy, ignore_errors=True)
    shutil.copytree(ROOT, copy, ignore=shutil.ignore_patterns('.git', 'bin', 'docs', 'tools'))
    manifest = copy / 'manifest.xml'
    app = hashlib.md5((NAME + name).encode()).hexdigest().upper()
    manifest.write_text(re.sub(r' id="[0-9A-F]{32}"', f' id="{app}"', manifest.read_text(), count=1))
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
            file = copy / 'source' / (NAME + 'App.mc')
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
    return compile(copy, name, '-d', device)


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


def show(device, options, lang=None):
    """Builds the copy and waits until it runs. Returns the process id of the simulator."""
    file = variant(device, options)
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


def test(devices):
    devices = devices or ['fr965']
    files = parallel([lambda d=d: compile(ROOT, 'test-' + d, '-t', '-d', d) for d in devices])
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
    failed = False
    for device, file in zip(devices, logs):
        log = read(file)
        ok = 'PASSED' in log and 'FAILED' not in log and 'ERROR' not in log
        failed |= not ok
        print(device, *re.findall('Ran .*|PASSED.*|FAILED.*', log)) if ok else print(device, log)
    sys.exit(failed)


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
    if command in ('build', 'package', 'test'):
        check()
    if command == 'build':
        build(rest)
    elif command == 'package':
        package()
    elif command == 'test':
        test(rest)
    elif command == 'show' and rest:
        lang = next((o[5:] for o in rest[1:] if o.startswith('lang=')), None)
        pid = show(rest[0], [o for o in rest[1:] if not o.startswith('lang=')], lang)
        time.sleep(1.5)
        print(read(WORK / 'log').strip())
        print(f'Simulator process {pid}, until `tools/watch.py stop`, at most {LIMIT // 60} minutes.')
    elif command == 'stop':
        stop()
    elif command == 'compare' and len(rest) == 3:
        compare(*rest)
    else:
        sys.exit(__doc__)
