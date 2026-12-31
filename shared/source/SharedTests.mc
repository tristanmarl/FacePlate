import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

// Only in test builds: tools/watch.py test. The same file in TimeFirst and TimeFirst Pilot.

(:test)
function weekFollowsIso(logger as Logger) as Boolean {
    // Year, month, day, week. Around New Year a day can belong to the other year's week.
    var days = [
        [2020, 12, 31, 53], [2021, 1, 3, 53], [2021, 1, 4, 1], [2022, 1, 2, 52], [2023, 1, 1, 52], [2024, 2, 29, 9],
        [2024, 12, 29, 52], [2024, 12, 30, 1], [2025, 12, 28, 52], [2025, 12, 29, 1], [2026, 3, 29, 13],
        [2026, 10, 25, 43], [2026, 12, 31, 53], [2027, 1, 3, 53], [2027, 1, 4, 1], [2032, 12, 31, 53]
    ] as Array<Array<Number> >;
    for (var i = 0; i < days.size(); i++) {
        var day = days[i];
        // Local time, the first and the last minute of the day.
        var start = new Time.Moment(Gregorian.moment({:year => day[0], :month => day[1], :day => day[2], :hour => 12})
            .value() - System.getClockTime().timeZoneOffset);
        Test.assertEqualMessage(week(start), day[3], day.toString());
    }
    return true;
}

(:test)
function namesAreShort(logger as Logger) as Boolean {
    // As the simulator delivers them in German, Spanish, Hungarian, Finnish and Estonian.
    Test.assertEqual(capitals("Mo.", 4), "MO");
    Test.assertEqual(capitals("sáb.", 4), "SÁB");
    Test.assertEqual(capitals("Szom", 4), "SZOM");
    Test.assertEqual(capitals("maanantai", 4), "MAA");
    Test.assertEqual(capitals("juuni", 5), "JUUNI");
    Test.assertEqual(capitals("juuli", 5), "JUULI");
    return true;
}

(:test)
function valuesAreShort(logger as Logger) as Boolean {
    Test.assertEqual(shorten(9999), "9999");
    Test.assertEqual(shorten(10000), "10.0k");
    Test.assertEqual(shorten(12899), "12.8k");
    Test.assertEqual(percent(5000, 10000), 50);
    Test.assertEqual(percent(null, 10000), 0);
    Test.assertEqual(percent(5000, 0), 0);
    return true;
}

// Every setting has a name for each value, and its default is one of them.
(:test)
function settingsAreComplete(logger as Logger) as Boolean {
    Test.assertEqual(FIELDS.size(), NAMES.size());
    for (var i = 0; i < DEFAULTS.size(); i++) {
        Test.assertEqualMessage(choiceNames(i).size(), choiceValues(i).size(), "setting " + i);
        Test.assertMessage(choiceValues(i).indexOf(DEFAULTS[i]) >= 0, "default " + i);
    }
    return true;
}

// A MIP display shows exactly what was asked for, all accents differ and grays stay gray.
(:test)
function colorsFitTheDisplay(logger as Logger) as Boolean {
    if (!MIP) {
        Test.assertEqual(tone(0x7A8792), 0x7A8792);
        return true;
    }
    var seen = [0xFFFFFF, 0xFF5555] as Array<Number>;
    for (var i = 0; i < ACCENTS.size(); i++) {
        var color = tone(ACCENTS[i]);
        for (var shift = 0; shift < 24; shift += 8) {
            Test.assertEqualMessage((color >> shift & 0xFF) % 85, 0, color.format("%06X"));
        }
        Test.assertMessage(seen.indexOf(color) < 0, "twice: " + color.format("%06X"));
        seen.add(color);
    }
    Test.assertEqual(tone(0x000000), 0x000000);
    Test.assertEqual(tone(0xEEF1F3), 0xFFFFFF);
    Test.assertEqual(tone(0xC4C9CF), 0xFFFFFF);
    Test.assertEqual(tone(0x7A8792), 0xAAAAAA);
    Test.assertEqual(tone(0x303236), 0x555555);
    return true;
}

(:test)
function zonesAreKnown(logger as Logger) as Boolean {
    // 12:00 UTC on 2026-01-15 and 2026-07-15.
    var winter = new Time.Moment(1768478400);
    var summer = new Time.Moment(1784116800);
    var newYork = ZONES[ZONE_NAMES.indexOf("New York")];
    Test.assertEqual(zoneOffset(1, winter) as Number, 0);
    Test.assertEqual(zoneOffset(newYork, winter) as Number, -18000);
    Test.assertEqual(zoneOffset(newYork, summer) as Number, -14400);
    Test.assertEqual(zoneOffset(ZONES[ZONE_NAMES.indexOf("Delhi")], winter) as Number, 19800);

    Test.assertEqual(ZONE_NAMES.size(), ZONES.size());
    Test.assertEqual(ZONE_PLACES.size(), ZONES.size());
    for (var i = 0; i < ZONES.size(); i++) {
        Test.assertMessage(zoneOffset(ZONES[i], winter) != null, ZONE_NAMES[i]);
    }
    return true;
}

// Draws the face with every choice of every setting. A function that a watch lacks compiles and crashes only when it is
// reached, so run this on the Forerunner 70 too: it lacks the most.
(:test)
function everyChoiceDraws(logger as Logger) as Boolean {
    var screen = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)})
        .get() as BufferedBitmap;
    for (var i = 0; i < DEFAULTS.size(); i++) {
        var face = new FaceView();
        var values = choiceValues(i);
        for (var j = 0; j < values.size(); j++) {
            // The last line before a crash.
            logger.debug("setting " + i + " at " + values[j]);
            triedValue = values[j];
            triedIndex = i;
            face.onShow();
            face.onUpdate(screen.getDc());
        }
        triedIndex = -1;
        // Stops Pilot's timer, a watch has only a few.
        face.onHide();
        face.free();
    }
    return true;
}

(:test)
function sunsetCanBeAfterMidnight(logger as Logger) as Boolean {
    // Now, sunrise, sunset, expected: the next one, 1 for a sunrise, percent of the day.
    var days = [
        // 06:00 to 18:00.
        [18000, 21600, 64800, 21600, 1, 0], [43200, 21600, 64800, 64800, 0, 50], [64800, 21600, 64800, 21600, 1, 0],
        // 03:00 to 00:30, as Garmin may write it: 1800 or 88200.
        [49500, 10800, 1800, 1800, 0, 50], [49500, 10800, 88200, 1800, 0, 50],
        [900, 10800, 1800, 1800, 0, 98], [900, 10800, 88200, 1800, 0, 98],
        [7200, 10800, 1800, 10800, 1, 0], [7200, 10800, 88200, 10800, 1, 0]
    ] as Array<Array<Number> >;
    for (var i = 0; i < days.size(); i++) {
        var day = days[i];
        var event = sunEvent(day[0], day[1], day[2]);
        for (var j = 0; j < 3; j++) {
            Test.assertEqualMessage(event[j], day[j + 3], day + " gives " + event);
        }
    }
    return true;
}

// A face whose watch delivers what the test wants: the same for every complication, or one kind of weather.
(:test)
class OddFace extends FaceView {
    var odd as Complications.Value? = null;
    var weather as Number? = null;

    function initialize() {
        FaceView.initialize();
    }

    protected function read(type as Number) as Complications.Value? {
        if (type == Complications.COMPLICATION_TYPE_CURRENT_WEATHER && weather != null) {
            return weather;
        }
        // Times are whole seconds.
        var value = odd;
        return value instanceof Float && (type == Complications.COMPLICATION_TYPE_SUNRISE
            || type == Complications.COMPLICATION_TYPE_SUNSET) ? value.toNumber() : value;
    }

    protected function loadData() as Void {
        FaceView.loadData();
        // Nothing known, and the battery is low.
        _activity = new ActivityMonitor.Info();
        _steps = 0;
        _battery = 5;
        _phoneLost = true;
    }

    function drawBoth(screen as BufferedBitmap) as Void {
        onExitSleep();
        onShow();
        onUpdate(screen.getDc());
        onEnterSleep();
        onUpdate(screen.getDc());
    }
}

// Awake and in always-on. The data of a watch can be missing or out of range, the simulator's never is.
(:test)
function oddDataDraws(logger as Logger) as Boolean {
    var screen = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)})
        .get() as BufferedBitmap;
    var face = new OddFace();
    var odd = [null, 0, -5, 123456, -12.5] as Array<Complications.Value?>;
    for (var i = 0; i < DEFAULTS.size(); i++) {
        var values = choiceValues(i);
        // Only what shows data, and all fields are drawn the same way.
        if (values.indexOf(SLEEP_SCORE) < 0 || i > 0 && values.indexOf(RAIN) >= 0) {
            continue;
        }
        triedIndex = i;
        for (var j = 0; j < values.size(); j++) {
            triedValue = values[j];
            for (var k = 0; k < odd.size(); k++) {
                // The last line before a crash.
                logger.debug("setting " + i + " at " + values[j] + ", data " + odd[k]);
                face.odd = odd[k];
                face.drawBoth(screen);
            }
        }
    }
    // The upper left or top field shows the weather.
    triedIndex = 0;
    triedValue = Complications.COMPLICATION_TYPE_CURRENT_WEATHER as Number;
    face.odd = null;
    // One more than Garmin has.
    for (var i = 0; i <= Weather.CONDITION_UNKNOWN + 1; i++) {
        logger.debug("weather " + i);
        face.weather = i;
        face.drawBoth(screen);
    }
    triedIndex = -1;
    face.onHide();
    face.free();
    return true;
}

// A face on a watch that dims its screen when the test wants.
(:test)
class DimFace extends FaceView {
    var dim as Boolean = false;

    function initialize() {
        FaceView.initialize();
    }

    protected function screenIsDim() as Boolean {
        return dim;
    }

    function asleepAfterRedraw(screen as BufferedBitmap) as Boolean {
        onUpdate(screen.getDc());
        return _asleep;
    }
}

(:test)
function missedSleepIsNoticed(logger as Logger) as Boolean {
    var screen = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)})
        .get() as BufferedBitmap;
    var face = new DimFace();
    face.onShow();
    Test.assertMessage(!face.asleepAfterRedraw(screen), "awake on a bright screen");
    // Back from a notification, the screen went dim meanwhile.
    face.onHide();
    face.dim = true;
    face.onShow();
    Test.assertMessage(face.asleepAfterRedraw(screen), "asleep without being told");
    face.dim = false;
    Test.assertMessage(!face.asleepAfterRedraw(screen), "awake again without being told");
    // Told to wake up before the screen is bright.
    face.dim = true;
    face.onEnterSleep();
    face.onExitSleep();
    face.asleepAfterRedraw(screen);
    face.dim = false;
    Test.assertMessage(!face.asleepAfterRedraw(screen), "not stuck in always-on");
    // The settings show always-on on a bright screen, and so do the first redraws after waking up.
    face.onEnterSleep();
    Test.assertMessage(face.asleepAfterRedraw(screen), "asleep because it was told");
    face.onExitSleep();
    Test.assertMessage(!face.asleepAfterRedraw(screen), "awake because it was told");
    face.onHide();
    face.free();
    return true;
}
