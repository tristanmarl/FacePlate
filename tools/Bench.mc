import Toybox.Application;
import Toybox.Attention;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// The benchmark of tools/bench.py: several versions of both faces in one program, taking turns, so that load hits
// all alike. Versions.mc is generated next to this file: the faces, each in a module, and VERSIONS, APPS (0 TimeFirst,
// 1 Pilot), COLUMNS (0 the oldest, 1 the newer, 2 the working tree, NOW), BUILD, PROFILE, newFace(),
// loadFonts() and dropDials().

const ROUNDS = 5;
const CALLS = 6;

const SCENES = ["first", "second", "minute", "wake", "return", "aod", "aodAll", "aodNew", "zone", "wakeZone",
    "sweep", "interval", "fonts"] as Array<String>;
// From this one up to SWEEP: the second time zone and the other always-on colors.
const NEW_SCENES = 7;
// Pilot only: eight redraws a second, as its second hand sweeps.
const SWEEP = 10;
const INTERVAL = 11;
// Every font of a face asked for ten times, after all else: the first time of a block is in "first".
const FONTS = 12;

// Steps of a block, each is one redraw of the system: [step, scene, timed, milliseconds the clock moves
// afterwards].
const FIRST = 0;
const SETUP = 1;
const REDRAW = 2;
const ENTER = 3;
const EXIT = 4;
const RETURN = 5;
const LOAD = 6;

// The clock of the faces: it starts every block at 10:08 and moves only as the scenes say.
var benchMillis as Number = 0;

function benchNow() as Moment {
    var start = Gregorian.moment({:year => 2026, :month => 6, :day => 15, :hour => 10, :minute => 8});
    return new Time.Moment(start.value() - System.getClockTime().timeZoneOffset + benchMillis / 1000);
}

function benchClock() as Gregorian.Info {
    return Gregorian.info(benchNow(), Time.FORMAT_SHORT);
}

function benchTimer() as Number {
    return benchMillis;
}

// How often a face could not make its bitmaps. It draws without them, so its times are not those to compare.
var benchFailures as Number = 0;

function benchFailed(e as Exception) as Void {
    benchFailures++;
    System.println("F;" + e.getErrorMessage());
}

// The settings of the faces, by their numbers. What is not set has its default.
var benchSettings as Dictionary<Number, Number> = {} as Dictionary<Number, Number>;

function benchSetting(index as Number) as Number? {
    return benchSettings[index];
}

// Only a watch face may read complications, so the faces get these. Condition 0 is clear, sunrise and sunset are
// seconds since midnight.
function benchValue(type as Number) as Complications.Value? {
    switch (type) {
        case Complications.COMPLICATION_TYPE_CURRENT_WEATHER:
            return 0;
        case Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE:
            return 21.0;
        case Complications.COMPLICATION_TYPE_SUNRISE:
            return 18000;
        case Complications.COMPLICATION_TYPE_SUNSET:
            return 75600;
        case Complications.COMPLICATION_TYPE_HEART_RATE:
            return 62;
        case Complications.COMPLICATION_TYPE_CALORIES:
            return 412;
    }
    return 50;
}

// WatchFace does not run in an app, the faces extend this instead.
class BenchFace extends WatchUi.View {
    function initialize() {
        View.initialize();
    }

    function onEnterSleep() as Void {
    }

    function onExitSleep() as Void {
    }
}

// 2 is Tokyo's number in ZONES, 1002 the field ZONE_TIME. The setting numbers are those of the app's file.
function sceneSettings(app as Number, scene as Number) as Dictionary<Number, Number> {
    var set = {} as Dictionary<Number, Number>;
    if (scene == 6 || scene == 7) {
        // All data, or the whole dial.
        if (app == 0) {
            set.put(5, 2);
        } else {
            set.put(11, 1);
        }
    }
    if (scene >= NEW_SCENES && scene < SWEEP) {
        set.put(0, 1002);
        set.put(app == 0 ? 12 : 13, 21);
    }
    if (scene == 7) {
        // Bright, and the colors of the awake face. Pilot also marks the zone on the dial.
        set.put(app == 0 ? 11 : 12, 1);
        set.put(app == 0 ? 13 : 15, 1);
        if (app == 1) {
            set.put(14, 1);
        }
    }
    return set;
}

class BenchView extends WatchUi.View {
    var page as Number = 0;
    // Means by version and scene once a run is complete.
    var results as Array? = null;

    private var _face as BenchFace? = null;
    private var _samples as Array = [];
    private var _steps as Array = [];
    private var _step as Number = 0;
    private var _round as Number = 0;
    private var _turn as Number = 0;
    // The start of the redraw before, if it was one of "second".
    private var _previous as Number = -1;
    // Which statistics are next, -1 while the faces run.
    private var _stat as Number = -1;
    private var _means as Array = [];
    private var _callbacks as Number = 0;

    function initialize() {
        View.initialize();
        var stored = Application.Storage.getValue("results") as Array?;
        if (stored != null && stored[0] == BUILD) {
            results = stored[1] as Array;
            benchFailures = stored[2] as Number;
        } else {
            start();
        }
    }

    function start() as Void {
        results = null;
        benchFailures = 0;
        _round = 0;
        _turn = 0;
        _stat = -1;
        _samples = new [VERSIONS.size()];
        _means = new [VERSIONS.size()];
        for (var v = 0; v < VERSIONS.size(); v++) {
            var scenes = new [SCENES.size()];
            var means = new [SCENES.size()];
            for (var s = 0; s < SCENES.size(); s++) {
                scenes[s] = [];
            }
            _samples[v] = scenes;
            _means[v] = means;
        }
        System.println("START;" + VERSIONS.size() + ";" + ROUNDS + ";" + CALLS);
        block();
    }

    private function version() as Number {
        return (_round + _turn) % VERSIONS.size();
    }

    private function add(step as Number, scene as Number, timed as Boolean, millis as Number) as Void {
        _steps.add([step, scene, timed, millis]);
    }

    // The steps of one version. Before the timed redraws come untimed ones, to warm up.
    private function block() as Void {
        var v = version();
        System.println("BLOCK;" + _round + ";" + VERSIONS[v]);
        _face = null;
        dropDials();
        benchMillis = 0;
        benchSettings = {} as Dictionary<Number, Number>;
        _previous = -1;
        _steps = [];
        _step = 0;
        for (var i = 0; i < CALLS; i++) {
            add(FIRST, 0, true, 0);
        }
        var scenes = [1, 2, 3, 4, 5, 6, 7, 8, 9] as Array<Number>;
        if (APPS[v] == 1) {
            scenes.add(SWEEP);
        }
        for (var n = 0; n < scenes.size(); n++) {
            var scene = scenes[n];
            add(SETUP, scene, false, 0);
            // "second" warms up longer: what the first redraw after the setup leaves to do stretches the interval after.
            var warmUps = scene == 1 ? 3 : 1;
            // The profile adds everything up, so it has mostly the redraw that also a watch does most.
            var calls = PROFILE && scene == 1 ? 10 * CALLS : CALLS;
            if (scene == SWEEP) {
                // Two seconds: two redraws with a new second among sixteen.
                calls = 16;
            }
            for (var i = 0; i < warmUps + calls; i++) {
                var timed = i >= warmUps;
                if (scene == 3 || scene == 9) {
                    add(ENTER, scene, false, 0);
                    add(EXIT, scene, timed, 0);
                } else if (scene == 4) {
                    add(RETURN, scene, timed, 0);
                } else {
                    add(REDRAW, scene, timed, scene == SWEEP ? 125 : (scene == 1 || scene == 8 ? 1000 : 60000));
                }
            }
        }
        for (var i = 0; i < CALLS && !PROFILE; i++) {
            add(LOAD, FONTS, true, 0);
        }
    }

    private function record(scene as Number, value as Number) as Void {
        var list = (_samples[version()] as Array)[scene] as Array;
        list.add(value);
    }

    // Exactly one redraw of a face per callback, the watchdog counts per callback.
    function onUpdate(dc as Dc) as Void {
        if (results != null) {
            drawResults(dc);
            return;
        }
        if (_callbacks % 40 == 0) {
            light();
        }
        _callbacks++;
        if (_stat >= 0) {
            statistics();
            message(dc, "Sorting " + _stat);
        } else {
            step(dc);
        }
        WatchUi.requestUpdate();
    }

    private function step(dc as Dc) as Void {
        var now = System.getTimer();
        var v = version();
        var s = _steps[_step] as Array;
        var kind = s[0] as Number;
        var scene = s[1] as Number;
        var timed = s[2] as Boolean;
        if (kind == REDRAW && scene == 1) {
            if (timed && _previous >= 0) {
                record(INTERVAL, now - _previous);
            }
            // Not after the warm-up: it may have made the bitmaps anew.
            _previous = timed ? now : -1;
        } else {
            _previous = -1;
        }
        dc.clearClip();
        if (kind == FIRST) {
            if (_face != null) {
                (_face as BenchFace).onHide();
            }
            _face = null;
            dropDials();
            var from = System.getTimer();
            var face = newFace(v);
            face.onShow();
            face.onUpdate(dc);
            record(scene, System.getTimer() - from);
            _face = face;
        } else if (kind == LOAD) {
            var from = System.getTimer();
            for (var i = 0; i < 10; i++) {
                loadFonts(v);
            }
            record(scene, System.getTimer() - from);
        } else {
            var face = _face as BenchFace;
            if (kind == SETUP) {
                // Would make the bitmaps anew for every scene, too much weight in a profile.
                if (!PROFILE) {
                    face.onHide();
                }
                benchSettings = sceneSettings(APPS[v], scene);
                if (scene >= 5 && scene <= 7) {
                    face.onEnterSleep();
                } else {
                    face.onExitSleep();
                }
                face.onShow();
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
                dc.clear();
            } else if (kind == ENTER) {
                face.onEnterSleep();
                face.onUpdate(dc);
            } else {
                if (kind == RETURN) {
                    face.onHide();
                }
                var from = System.getTimer();
                if (kind == EXIT) {
                    face.onExitSleep();
                } else if (kind == RETURN) {
                    face.onShow();
                }
                face.onUpdate(dc);
                var took = System.getTimer() - from;
                if (timed) {
                    record(scene, took);
                }
            }
        }
        benchMillis += s[3] as Number;
        progress(dc, VERSIONS[v]);
        _step++;
        if (_step < _steps.size()) {
            return;
        }
        _turn++;
        if (_turn == VERSIONS.size()) {
            _turn = 0;
            _round++;
        }
        if (_round == ROUNDS) {
            _face = null;
            dropDials();
            if (PROFILE) {
                // Its times are not worth keeping. The watch writes the profile of an app that ends.
                System.println("END");
                System.exit();
            }
            _stat = 0;
        } else {
            block();
        }
    }

    // One version and scene per callback.
    private function statistics() as Void {
        var v = _stat / SCENES.size();
        var scene = _stat % SCENES.size();
        var list = (_samples[v] as Array)[scene] as Array;
        var count = list.size();
        if (count > 0) {
            var sorted = [] as Array<Number>;
            var sum = 0;
            for (var i = 0; i < count; i++) {
                var value = list[i] as Number;
                sum += value;
                var at = sorted.size();
                sorted.add(value);
                while (at > 0 && sorted[at - 1] > value) {
                    sorted[at] = sorted[at - 1];
                    at--;
                }
                sorted[at] = value;
            }
            var mean = sum.toFloat() / count;
            var median = (sorted[(count - 1) / 2] + sorted[count / 2]) / 2.0;
            var means = _means[v] as Array;
            means[scene] = mean;
            System.println("R;" + VERSIONS[v] + ";" + SCENES[scene] + ";" + count + ";" + median.format("%.1f") + ";"
                + mean.format("%.2f") + ";" + sorted[0] + ";" + sorted[count - 1]);
        }
        _stat++;
        if (_stat == VERSIONS.size() * SCENES.size()) {
            results = _means;
            Application.Storage.setValue("results",
                [BUILD, _means, benchFailures] as Array<Application.Storage.ValueType>);
            System.println("END");
        }
    }

    private function light() as Void {
        if (Attention has :backlight) {
            try {
                Attention.backlight(true);
            } catch (e instanceof Lang.Exception) {
                // AMOLED watches refuse to stay bright for long.
            }
        }
    }

    private function message(dc as Dc, text as String) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() / 2, Graphics.FONT_XTINY, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // After the timing, over the face.
    private function progress(dc as Dc, label as String) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * 7 / 8, Graphics.FONT_XTINY,
            (_round + 1) + "/" + ROUNDS + " " + label, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Mean milliseconds, one page per app. NOW comes first: the rows without the oldest are at the narrow bottom.
    private function drawResults(dc as Dc) as Void {
        var w = dc.getWidth();
        var font = Graphics.getVectorFont({:face => "RobotoCondensedBold", :size => w * 28 / 454}) as FontType?;
        if (font == null) {
            font = Graphics.FONT_XTINY;
        }
        var across = [240, 303, 366] as Array<Number>;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        cell(dc, w, 227, 40, font, (page == 0 ? "TimeFirst" : "Pilot") + ", ms", Graphics.TEXT_JUSTIFY_CENTER);
        for (var v = 0; v < VERSIONS.size(); v++) {
            if (APPS[v] != page) {
                continue;
            }
            var x = across[2 - COLUMNS[v]];
            var label = VERSIONS[v];
            label = label.substring((label.find(" ") as Number) + 1, label.length()) as String;
            dc.setColor(0xFFFF00, Graphics.COLOR_TRANSPARENT);
            cell(dc, w, x, 75, font, label, Graphics.TEXT_JUSTIFY_RIGHT);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            for (var s = 0; s < SCENES.size(); s++) {
                var mean = ((results as Array)[v] as Array)[s] as Float?;
                if (mean != null) {
                    cell(dc, w, x, 101 + 25 * s, font, mean.format("%.1f"), Graphics.TEXT_JUSTIFY_RIGHT);
                }
            }
        }
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        for (var s = 0; s < SCENES.size(); s++) {
            cell(dc, w, 170, 101 + 25 * s, font, SCENES[s], Graphics.TEXT_JUSTIFY_RIGHT);
        }
        if (benchFailures > 0) {
            dc.setColor(0xFF5A5F, Graphics.COLOR_TRANSPARENT);
            cell(dc, w, 227, 418, font, "NO BITMAP: " + benchFailures + "x", Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    // In pixels of a 454 px screen.
    private function cell(dc as Dc, w as Number, x as Number, y as Number, font as FontType, text as String,
            justify as Number) as Void {
        dc.drawText(x * w / 454, y * w / 454, font, text, justify | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

// Tap or up and down: the other app. START: run again. BACK leaves.
class BenchDelegate extends WatchUi.BehaviorDelegate {
    private var _view as BenchView;

    function initialize(view as BenchView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onTap(clickEvent as ClickEvent) as Boolean {
        return turn();
    }

    function onNextPage() as Boolean {
        return turn();
    }

    function onPreviousPage() as Boolean {
        return turn();
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        if (keyEvent.getKey() != WatchUi.KEY_ENTER) {
            return false;
        }
        if (_view.results != null) {
            _view.start();
            WatchUi.requestUpdate();
        }
        return true;
    }

    private function turn() as Boolean {
        _view.page = 1 - _view.page;
        WatchUi.requestUpdate();
        return true;
    }
}

class BenchApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new BenchView();
        return [view, new BenchDelegate(view)];
    }
}
