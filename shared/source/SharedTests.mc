import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;
import Toybox.WatchUi;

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

// Every size that the faces ask for. A bitmap font is as high as the vector font that it stands in for.
(:test)
function fontsLoad(logger as Logger) as Boolean {
    var faces = ["RobotoCondensedBold", "RobotoCondensedRegular"] as Array<String>;
    var sizes = [
        [172, 72, 60, 48, 44, 43, 41, 40, 38, 36, 32, 28, 24], [172, 59, 44, 43, 41, 40, 36, 32, 28, 24]
    ] as Array<Array<Number> >;
    for (var i = 0; i < faces.size(); i++) {
        for (var j = 0; j < sizes[i].size(); j++) {
            var size = sizes[i][j];
            logger.debug(faces[i] + " " + size);
            var height = Graphics.getFontHeight(font(faces[i], size));
            Test.assert(height > 0);
            if (BITMAP_FONTS) {
                Test.assertMessage((height - toScreen(size)).abs() <= 1, faces[i] + " " + size + " is " + height);
            }
        }
    }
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

(:test)
function highAndLowAreShort(logger as Logger) as Boolean {
    Test.assertEqual(highLow(14, 6, false), "14/6°");
    Test.assertEqual(highLow(14.4, 5.6, false), "14/6°");
    Test.assertEqual(highLow(-10.2, -17.8, false), "-10/-18°");
    // Halves go up, as Math.round() does for the temperature of the weather field.
    Test.assertEqual(highLow(-2.5, -3.5, false), "-2/-3°");
    Test.assertEqual(highLow(-0.4, -0.6, false), "0/-1°");
    Test.assertEqual(highLow(38.9, 28.9, true), "102/84°");
    Test.assertEqual(highLow(-23.3, -30, true), "-10/-22°");
    Test.assertEqual(highLow(null, 6, false), "--");
    Test.assertEqual(highLow(14, null, true), "--");
    return true;
}

(:test)
function batteryDaysAndPressureFormat(logger as Logger) as Boolean {
    Test.assertEqual(batteryDays(14.6), "15d");
    Test.assertEqual(batteryDays(1.0), "1d");
    // Rounds up to 1d instead of 24h.
    Test.assertEqual(batteryDays(0.99), "1d");
    Test.assertEqual(batteryDays(0.5), "12h");
    Test.assertEqual(batteryDays(0.0), "0h");
    Test.assertEqual(batteryDays(-1.0), "--");
    Test.assertEqual(batteryDays(null), "--");

    Test.assertEqual(pressureText(101325.0, false), "1013");
    Test.assertEqual(pressureText(101325.0, true), "29.92");
    Test.assertEqual(pressureText(98540.0, false), "985");
    Test.assertEqual(pressureText(98540.0, true), "29.10");
    Test.assertEqual(pressureText(0, false), "--");
    Test.assertEqual(pressureText(-50, true), "--");
    Test.assertEqual(pressureText(null, false), "--");
    return true;
}

// Verifies device-gated data (solar, barometer) hides on watches without the hardware.
(:test)
function deviceCapabilitiesMatchMenu(logger as Logger) as Boolean {
    var solar = Complications.COMPLICATION_TYPE_SOLAR_INPUT as Number;
    var pressure = Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE as Number;
    var hasSolar = System.getSystemStats().solarIntensity != null && complicationOf(solar) != null;
    var hasBaro = ActivityMonitor.getInfo() has :floorsClimbed && complicationOf(pressure) != null;
    logger.debug("solar=" + hasSolar + " pressure=" + hasBaro
        + " solarComp=" + (complicationOf(solar) != null)
        + " solarStat=" + System.getSystemStats().solarIntensity
        + " pressComp=" + (complicationOf(pressure) != null));
    Test.assertEqualMessage(lacks(solar), !hasSolar, "solar menu matches watch");
    Test.assertEqualMessage(lacks(pressure), !hasBaro, "pressure menu matches watch");
    // Menu never lists unavailable options, and lists available ones.
    var list = choiceList("", 0);
    Test.assertEqualMessage(list.findItemById(solar) >= 0, hasSolar, "solar in field menu");
    Test.assertEqualMessage(list.findItemById(pressure) >= 0, hasBaro, "pressure in field menu");
    Test.assertMessage(list.findItemById(BATTERY_DAYS) >= 0, "battery days always in field menu");
    return true;
}

// Every field but the digital time and the empty one has an icon.
(:test)
function iconsHaveWidths(logger as Logger) as Boolean {
    for (var i = 0; i < FIELDS.size(); i++) {
        var none = FIELDS[i] == TIME || FIELDS[i] == EMPTY;
        Test.assertEqualMessage(outlineWidth(FIELDS[i]) == 0, none, NAMES[i]);
    }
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

// Everything behind "Customize", without pushing a view or storing: the menus with the name of every choice, the lists,
// and a full round through every preview.
(:test)
function settingsOpen(logger as Logger) as Boolean {
    var menu = (Application.getApp().getSettingsView() as Array)[0] as Menu2;
    Test.assert(menu.getItem(0) != null);
    Test.assert(dataMenu().getItem(0) != null);
    Test.assert(alwaysOnMenu().getItem(0) != null);
    var screen = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)})
        .get() as BufferedBitmap;
    for (var i = 0; i < DEFAULTS.size(); i++) {
        // The last line before a crash.
        logger.debug("setting " + i);
        var values = choiceValues(i);
        for (var j = 0; j < values.size(); j++) {
            triedValue = values[j];
            triedIndex = i;
            Test.assert(settingsMenu("", [""] as Array<String>, [i] as Array<Number>) != null);
            Test.assert(choiceName(i).length() > 0);
        }
        triedIndex = -1;
        if (!isLook(i)) {
            Test.assert(choiceList("", i).findItemById(setting(i)) >= 0);
            continue;
        }
        var view = new PreviewView(i);
        var delegate = new PreviewDelegate(view, menu, i);
        view.onShow();
        for (var j = 0; j < values.size(); j++) {
            view.onUpdate(screen.getDc());
            delegate.onNextPage();
        }
        Test.assertEqual(triedValue, DEFAULTS[i]);
        delegate.onPreviousPage();
        Test.assertEqual(triedValue, values[(values.indexOf(DEFAULTS[i]) + values.size() - 1) % values.size()]);
        view.onHide();
        // Leaving the preview without a choice brings the old look back.
        Test.assertEqual(setting(i), DEFAULTS[i]);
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
    var sky as Weather.CurrentConditions? = null;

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

    protected function conditions() as Weather.CurrentConditions? {
        return sky;
    }

    protected function loadData() as Void {
        FaceView.loadData();
        // Nothing known, and the battery is low.
        _activity = new ActivityMonitor.Info();
        _steps = 0;
        _battery = 5;
        _batteryDays = null;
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
    // The first field shows the weather.
    triedIndex = 0;
    // No weather, one that knows nothing, and extremes.
    var empty = new Weather.CurrentConditions();
    var extreme = new Weather.CurrentConditions();
    extreme.uvIndex = 11.6;
    extreme.windSpeed = 60.0;
    extreme.windBearing = -30;
    extreme.highTemperature = -40;
    extreme.lowTemperature = -55.5;
    extreme.precipitationChance = 100;
    var skies = [null, empty, extreme] as Array<Weather.CurrentConditions?>;
    var types = [RAIN, UV, WIND, HIGH_LOW] as Array<Number>;
    for (var i = 0; i < types.size(); i++) {
        triedValue = types[i];
        for (var j = 0; j < skies.size(); j++) {
            logger.debug("sky " + j + " for " + types[i]);
            face.sky = skies[j];
            face.drawBoth(screen);
        }
    }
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

// Another app can leave no graphics memory for the pictures and the bundled fonts. Plain is fine then, a crash is not.
(:test)
function fullMemoryDraws(logger as Logger) as Boolean {
    var screen = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)})
        .get() as BufferedBitmap;
    // Until not even a tiny bitmap fits. Only what get() returns stays in memory, references alone are thrown out again
    // and it never fills up.
    var held = [] as Array<BufferedBitmap>;
    var sizes = [200, 64, 16] as Array<Number>;
    for (var i = 0; i < sizes.size(); i++) {
        var full = false;
        while (!full) {
            try {
                held.add(Graphics.createBufferedBitmap({:width => sizes[i], :height => sizes[i]}).get()
                    as BufferedBitmap);
            } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
                full = true;
            }
        }
    }
    logger.debug(held.size() + " bitmaps fill the memory");
    var face = new OddFace();
    face.odd = 12345;
    var values = choiceValues(ALWAYS_ON);
    for (var i = 0; i < values.size(); i++) {
        // The last line before a crash.
        logger.debug("always-on " + values[i]);
        triedValue = values[i];
        triedIndex = ALWAYS_ON;
        face.drawBoth(screen);
    }
    triedIndex = -1;
    face.onHide();
    face.free();
    logger.debug("preview");
    var view = new PreviewView(ACCENT);
    view.onShow();
    view.onUpdate(screen.getDc());
    view.onHide();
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
