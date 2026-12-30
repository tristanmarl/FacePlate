#!/usr/bin/env python3
"""Builds, tests and shows the face. The same file in TimeFirst and TimeFirst Pilot.

tools/watch.py build [device ...]     strict builds, fr965 also as bin/<name>.prg
tools/watch.py package                store and beta package for all watches
tools/watch.py test [device ...]      unit tests in the simulator
tools/watch.py show device [option]   the face in a fresh simulator, which stays ours until stop
    4=0xE8F53C                        another default for a setting, its number as in the app's file
    time=2026-03-28T10:08             a fixed time
    asleep                            as it looks while asleep
    lang=7                            language of the watch, as in simulator.ini (0 English, 7 German)
    'from=>to'                        any other change in the code of the test copy
tools/watch.py stop                   ends the simulator and restores its settings
tools/watch.py compare a b l,t,r,b    how two screenshots differ within a frame

The Mac has one simulator: test and show wait for their turn in the queue of tools/sim.sh. After show
it is given back by stop, when the simulator is closed, or 10 minutes after the last start.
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
          'monkey.beta.jungle', 'tools/watch.py', 'tools/sim.sh']
GARMIN = Path.home() / 'Library/Application Support/Garmin/ConnectIQ'
SDK = Path((GARMIN / 'current-sdk.cfg').read_text().strip()) / 'bin'
INI = GARMIN / 'simulator.ini'
WORK = Path(tempfile.gettempdir()) / 'timefirst'
STATE = WORK / 'pid'
BACKUP = WORK / 'simulator.ini'
# The place in the queue: a detached sim.sh keeps it, since show ends long before the simulator does.
HOLDER = WORK / 'holder'
HELD = WORK / 'held'
UNTIL = WORK / 'until'
STARTER = WORK / 'starter'
HOLD = int(os.environ.get('WATCH_HOLD', 600))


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


def sim(function):
    """One of the functions of sim.sh, so that everybody handles the simulator the same way."""
    return subprocess.run(['bash', '-c', 'source "$1"; ' + function, 'bash', ROOT / 'tools/sim.sh'], stdout=subprocess.PIPE,
                          text=True, env={**os.environ, 'SDK': str(SDK.parent)})


def running():
    return [int(p) for p in sim('sim_pid').stdout.split()]


def wait(until, seconds):
    end = time.time() + seconds
    while not until():
        if time.time() > end:
            return False
        time.sleep(.2)
    return True


def read(file):
    try:
        return file.read_text()
    except FileNotFoundError:
        return ''


def alive(pid):
    state = subprocess.run(['ps', '-o', 'stat=', '-p', str(pid)], capture_output=True, text=True).stdout.strip()
    return pid > 0 and state[:1] not in ('', 'Z')


def take():
    """Waits for the simulator, unless it is still ours from the last start."""
    WORK.mkdir(exist_ok=True)
    starter = int(read(STARTER) or 0)
    if starter != os.getpid() and alive(starter):
        print('waiting for another watch.py to finish', file=sys.stderr)
        wait(lambda: not alive(starter), 2400)
    STARTER.write_text(str(os.getpid()))
    UNTIL.write_text(str(time.time() + HOLD))
    if HELD.exists() and alive(int(read(HOLDER) or 0)):
        return
    HELD.unlink(missing_ok=True)
    UNTIL.unlink()
    # Not on our output: whoever reads it would wait until the holder ends.
    with open(WORK / 'holder.log', 'w') as out, open(WORK / 'holder.log') as told:
        # The close after hold runs even if hold is killed, and before the place is free again.
        holder = subprocess.Popen(
            [ROOT / 'tools/sim.sh', 'sh', '-c', 'export PLACE=$PPID; "$@" hold; "$@" close', 'sh', sys.executable, __file__],
            stdin=subprocess.DEVNULL, stdout=out, stderr=out, start_new_session=True)
        HOLDER.write_text(str(holder.pid))
        try:
            while not HELD.exists():
                print(told.read(), end='', file=sys.stderr, flush=True)
                if holder.poll() is not None:
                    sys.exit('No place for the simulator.')
                time.sleep(.2)
            print(told.read(), end='', file=sys.stderr)
        except BaseException:
            if holder.poll() is None:
                os.killpg(holder.pid, signal.SIGTERM)
            raise
    UNTIL.write_text(str(time.time() + HOLD))


def hold():
    """Runs inside sim.sh. Ends on stop, at the time limit, or when the simulator is gone."""
    def ours():
        pids = read(STATE).split()
        return bool(pids) and int(pids[0]) in running()

    place = int(os.environ['PLACE'])
    HELD.write_text(str(place))
    # While a start is at work, there is not always a simulator.
    while HELD.exists() and alive(place) and time.time() < float(read(UNTIL) or 'inf') \
            and (alive(int(read(STARTER) or 0)) or ours()):
        time.sleep(1)
    HELD.unlink(missing_ok=True)


def close():
    """Only what this script started."""
    pids = [int(p) for p in read(STATE).split()]
    if pids and pids[0] not in running():
        del pids[0]
    for pid in pids:
        try:
            os.kill(pid, signal.SIGTERM)
        except ProcessLookupError:
            pass
    if pids and not wait(lambda: pids[0] not in running(), 6) and pids[0] in running():
        os.kill(pids[0], signal.SIGKILL)
    STATE.unlink(missing_ok=True)


def restore():
    """Only the line we changed, others change other lines."""
    if BACKUP.exists():
        line = re.search('^Language=.*$', BACKUP.read_text(), re.M)
        if line and INI.exists():
            INI.write_text(re.sub('^Language=.*$', line[0], INI.read_text(), flags=re.M))
        BACKUP.unlink()


def stop():
    """Closes the simulator and lets the next one have it."""
    close()
    restore()
    STARTER.unlink(missing_ok=True)
    holder = int(read(HOLDER) or 0)
    if HELD.exists():
        HELD.unlink(missing_ok=True)
        wait(lambda: not alive(holder), 10)
    HOLDER.unlink(missing_ok=True)


def start(file, device, lang=None, tests=False):
    """Always a fresh simulator, a used one keeps showing the old build."""
    take()
    close()
    if lang is not None and INI.exists():
        if not BACKUP.exists():
            shutil.copy(INI, BACKUP)
        INI.write_text(re.sub('^Language=.*$', 'Language=' + lang, INI.read_text(), flags=re.M))
    # The place is ours, so a simulator that is still open was left by the one before: sim_start ends it.
    if sim('sim_start').returncode:
        sim('sim_stop')
        stop()
        sys.exit('The simulator does not start. Is a big build running?')
    pid = running()[0]
    STATE.write_text(str(pid))
    log = open(WORK / 'log', 'w+')
    run = subprocess.Popen([SDK / 'monkeydo', file, device, *(['-t'] if tests else [])], stdout=log, stderr=log,
                           start_new_session=True)
    STATE.write_text(f'{pid} {run.pid}')
    return run


def test(devices):
    devices = devices or ['fr965']
    files = parallel([lambda d=d: compile(ROOT, 'test-' + d, '-t', '-d', d) for d in devices])
    failed = False
    try:
        for device, file in zip(devices, files):
            run = start(file, device, tests=True)
            done = wait(lambda: run.poll() is not None or 'Ran ' in (WORK / 'log').read_text(), 40)
            time.sleep(.3)
            log = (WORK / 'log').read_text()
            ok = done and 'PASSED' in log and 'FAILED' not in log and 'ERROR' not in log
            failed |= not ok
            print(device, *re.findall('Ran .*|PASSED.*|FAILED.*', log)) if ok else print(device, log)
    finally:
        stop()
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
        file = variant(rest[0], [o for o in rest[1:] if not o.startswith('lang=')])
        if file is None:
            sys.exit(1)
        for attempt in range(2):
            start(file, rest[0], lang)
            # Sometimes the simulator misses the first load.
            if wait(lambda: 'RUNNING' in (WORK / 'log').read_text(), 10):
                break
        else:
            log = (WORK / 'log').read_text()
            stop()
            sys.exit('The face does not start: ' + log)
        time.sleep(1.5)
        STARTER.unlink()
        print((WORK / 'log').read_text().strip())
        print(f'The simulator stays ours until `tools/watch.py stop`, at most {HOLD / 60:g} minutes.')
    elif command == 'stop':
        stop()
    elif command == 'hold':
        hold()
    elif command == 'close':
        # Left behind when hold was killed.
        if read(HELD) == os.environ.get('PLACE'):
            HELD.unlink(missing_ok=True)
        close()
        restore()
    elif command == 'compare' and len(rest) == 3:
        compare(*rest)
    else:
        sys.exit(__doc__)
