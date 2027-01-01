#!/usr/bin/env python3
"""tools/pictures.py [app]    makes all pictures in the docs of timefirst or pilot again, without a name of both, from
the faces as they are now. Takes about two minutes.

The fr965 simulator shows one scene after the other with fixed values, each is captured from outside, and
tools/pictures.swift draws the pictures. Needs a Retina display and the permission to record the screen.
The device icons stay as they are.
"""
import re, shutil, subprocess, sys, time
sys.dont_write_bytecode = True
import watch
from watch import APPS, ROOT, WORK

SCENE = 1000
DRAW = WORK / 'pictures'

# The next scene every SCENE ms. A scene is reported once it was drawn, that is when it is drawn again.
COMMON = '''    private var _begin as Number = -1;
    private var _redraw as Toybox.Timer.Timer = new Toybox.Timer.Timer();
    private var _scene as Number = 0;
    private var _draws as Number = 0;
    function redraw() as Void { Toybox.WatchUi.requestUpdate(); }
    function nextScene(count as Number) as Void {
        if (_begin < 0) { _begin = System.getTimer(); _redraw.start(method(:redraw), 60, true); }
        var n = (System.getTimer() - _begin) / %d %% count;
        if (n != _scene) { _scene = n; _draws = 0; load(); }
        _draws++;
        if (_draws == 3) { System.println("SCENE " + n); }
    }
    function sceneNow(minute as Number) as Toybox.Time.Moment {
        return Toybox.Time.Gregorian.moment({:year => 2026, :month => 12, :day => 28, :hour => 0, :minute => 0})
            .add(new Toybox.Time.Duration(minute * 60))
            .subtract(new Toybox.Time.Duration(Toybox.System.getClockTime().timeZoneOffset)) as Toybox.Time.Moment;
    }
''' % SCENE
LOAD = '    private function load() as Void {'
# Draws the icons of all values instead of the face in one scene, for the picture of the values.
ICONS = '''        dc.setAntiAlias(true);

%s=>        dc.setAntiAlias(true);
        if (_scene == %d) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            for (var k = 0; k < FIELDS.size() - 1; k++) { drawIcon(dc, C - 140 + k %% 6 * 56, C - 107 + k / 6 * 60, FIELDS[k]); }
            return;
        }
%s'''
FIXED = '''_phoneLost = false; _battery = 84; _sunRises = false; _is24Hour = true;
        _condition = Toybox.Weather.CONDITION_PARTLY_CLOUDY;'''


def types(*names):
    return '[' + ', '.join(n if n in ('EMPTY', 'UV', 'WIND', 'HIGH_LOW') else 'Complications.COMPLICATION_TYPE_' + n for n in names) + '] as Array<Number>'


def texts(*values):
    return '[' + ', '.join(f'"{v}"' for v in values) + '] as Array<String>'


def time_first():
    """0 to 7 the colors, 8 other data, 9 time and date only, 10 and 11 always-on, 12 two fields, 13 the icons."""
    line = '        if (_asleep && !MIP) {'
    return 14, [
        ICONS % (line, 13, line),
        '        var now = Time.now();=>        nextScene(14); var now = sceneNow(608);',
        'today.sec.format("%02d")=>"12"',
        '            if (_fields[i] == Complications.COMPLICATION_TYPE_HEART_RATE || _fields[i] == ZONE_TIME) {=>'
        '            if (_fields[i] == ZONE_TIME) {',
        f'''{LOAD}=>{COMMON}
{LOAD}
        loadData();
        var s = _scene; _asleep = s == 10 || s == 11; _alwaysOn = s == 11 ? 2 : 0; _colored = true;
        _accent = ACCENTS[s < 8 ? s : (s == 8 ? 0 : 3)];
        {FIXED}
        _fields = {types('CURRENT_WEATHER', 'SUNRISE', 'HEART_RATE', 'CALORIES')}; _values = {texts('12°', '16:07', 62, 164)};
        _arcTypes = {types('BODY_BATTERY', 'STEPS')}; _arcValues = {texts(64, 7420)};
        _arcs = [LIT * 64 / 100, LIT * 74 / 100] as Array<Number>;
        if (s == 8) {{
            _fields = {types('HIGH_LOW', 'WIND', 'UV', 'FLOORS_CLIMBED')}; _values = {texts('14/6°', 14, 3, 8)};
            _windBearing = 225;
            _arcTypes = {types('SUNRISE', 'BODY_BATTERY')}; _arcValues = {texts('16:07', 64)};
            _arcs = [LIT * 28 / 100, LIT * 64 / 100] as Array<Number>;
        }}
        _smallBattery = s != 9;
        if (s == 12) {{ _fields[2] = EMPTY; _fields[3] = EMPTY; }}
        if (s == 9) {{
            _fields = {types(*['EMPTY'] * 4)}; _values = {texts('', '', '', '')};
            _arcTypes = {types('EMPTY', 'EMPTY')}; _arcValues = {texts('', '')}; _arcs = [-1, -1] as Array<Number>;
        }}
    }}
    function loadBefore() as Void {{''']


def pilot(moving):
    """0 to 7 the colors, 8 and 9 always-on, 10 half past twelve, 11 other data, 12 the icons. Moving: every second minute of an hour."""
    count, scene, minute = (31, '0', '608 + 2 * _scene') if moving else \
        (13, '_scene', '_scene == 10 ? 750 : (_scene == 11 ? 112 : 608)')
    line = '        var dim = _asleep && !MIP;'
    return count, [
        ICONS % (line, 99 if moving else 12, line), '4=1',
        '        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);=>'
        f'        nextScene({count}); var today = Gregorian.info(sceneNow({minute}), Time.FORMAT_SHORT);',
        '            var second = _secondHand == 1 ? today.sec * 1000 : (_secondOffset + System.getTimer()) % 60000;=>'
        '            var second = 37500;',
        'var value = pulse();=>var value = _values[i];',
        '            loadTriangle();=>',
        f'''{LOAD}=>{COMMON}
{LOAD}
        loadData();
        var s = {scene}; _asleep = s == 8 || s == 9; _wholeDial = s == 9; _colored = s >= 11;
        _accent = ACCENTS[s < 8 ? s : (s == 11 ? 4 : 0)]; _placedMinute = -1;
        {FIXED}
        _ringPart = 74; _trianglePart = 84; _sunAngle = 58020 * Math.PI / 21600;
        _fields = {types('CURRENT_WEATHER', 'HEART_RATE', 'STEPS')}; _values = {texts('12°', 62, 7420)};
        if (s == 11) {{ _fields = {types('SUNRISE', 'STEPS', 'BATTERY')}; _values = {texts('16:07', '12.8k', '84%')}; }}
    }}
    function loadBefore() as Void {{''']


def capture(app, name, count, options):
    """One capture of every scene, taken while the simulator shows it for sure."""
    folder = WORK / 'captures' / name
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    pid = watch.show(app, 'fr965', options, '0')
    window = subprocess.run([DRAW, 'window', pid], capture_output=True, text=True).stdout.strip()
    if not window:
        sys.exit('No window of the simulator.')
    shown = lambda: re.findall(r'SCENE (\d+)', watch.read(WORK / 'log'))
    missing, end, last = set(range(count)), time.time() + 3 * count * SCENE / 1000 + 20, 0
    while missing:
        if time.time() > end:
            sys.exit(f'{name}: no capture of the scenes {sorted(missing)}')
        scenes = shown()
        if len(scenes) == last:
            time.sleep(.05)
            continue
        last, scene = len(scenes), int(scenes[-1])
        if scene not in missing:
            continue
        time.sleep(.4)
        file = folder / f'{scene:02d}.png'
        subprocess.run(['screencapture', '-o', '-x', '-l', window, file], check=True)
        # The next scene may already have begun: then this one gets another try in the next round.
        if len(shown()) == last:
            missing.discard(scene)
    return folder


if __name__ == '__main__':
    apps = sys.argv[1:] or list(APPS)
    if len(apps) > len(APPS) or any(app not in APPS for app in apps):
        sys.exit(__doc__)
    WORK.mkdir(exist_ok=True)
    subprocess.run(['swiftc', '-O', '-suppress-warnings', ROOT / 'tools/pictures.swift', '-o', DRAW], check=True)
    jobs = [('timefirst', 'tf', *time_first()), ('pilot', 'pp', *pilot(False)), ('pilot', 'gif', *pilot(True))]
    try:
        folders = [(job[0], job[1], capture(*job)) for job in jobs if job[0] in apps]
    finally:
        watch.stop()
    for app, name, folder in folders:
        subprocess.run([DRAW, name, folder, ROOT / app / 'docs'], check=True)
