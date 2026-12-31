import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

// The dial with all that never changes. It is drawn when a face first needs it and copied from then on. It stays while
// the face is hidden, drawing it again took 350 ms on a watch. The preview in the settings is a second face and shares
// it. Null on MIP and without graphics memory, then the surface is black.
var dialBack as BufferedBitmap? = null;

// What a face knows, its surface and how its icons look. The same file in TimeFirst and TimeFirst Pilot.
class DataFace extends WatchUi.WatchFace {
    protected const WHITE = 0xEEF1F3;
    // Gray icons. ICON_DIM in Look.mc is for the parts of them that stand back.
    protected const ICON = 0xB8C0C7;
    // Luminous paint in always-on: the hands or the time, with the setting AOD_COLOR at Lume.
    protected const NIGHT = 0x46945E;
    // The same at its brightest.
    protected const GLOW = 0x78FFA2;
    // The display has 16 bit colors. Neighboring rows change their color at different places, that hides the steps.
    private const DITHER = [0, 2, 1, 3] as Array<Number>;

    // English whatever the watch's language is, unless the setting DATE says otherwise.
    protected const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;

    // Not written with the Latin, Greek or Cyrillic letters of Roboto, or too long (Vietnamese).
    protected const ENGLISH_ONLY = [
        System.LANGUAGE_ARA, System.LANGUAGE_CHS, System.LANGUAGE_CHT, System.LANGUAGE_HEB, System.LANGUAGE_JPN,
        System.LANGUAGE_KOR, System.LANGUAGE_THA, System.LANGUAGE_VIE
    ] as Array<System.Language>;

    // Field icons, relative to the icon's center and the text baseline.
    protected const HEART = [[-14, -14], [14, -14], [0, 0]] as Array<Point2D>;
    protected const FLAME = [
        [1, -28], [4, -20], [11, -10], [8, -3], [0, 1], [-8, -3],
        [-11, -10], [-10, -16], [-6, -20], [-3, -16], [-2, -22]
    ] as Array<Point2D>;
    protected const MOON = [
        [3, -23], [-3, -23], [-7, -20], [-10, -16], [-11, -10], [-9, -5], [-5, -2], [1, -1], [6, -3],
        [10, -6], [11, -8], [6, -6], [1, -8], [-2, -11], [-4, -16], [-3, -20]
    ] as Array<Point2D>;
    protected const BOLT = [[3, -7], [-5, 2], [0, 2], [-3, 9], [6, -1], [1, -1]] as Array<Point2D>;
    protected const ARROW_UP = [[-5, -20], [0, -26], [5, -20]] as Array<Point2D>;
    protected const ARROW_DOWN = [[-5, -26], [5, -26], [0, -20]] as Array<Point2D>;

    protected const STAIRS = [
        [-14, 0], [-14, -7], [-7, -7], [-7, -13], [0, -13], [0, -19], [7, -19], [7, -25], [14, -25], [14, 0]
    ] as Array<Point2D>;
    protected const BELL = [
        [-3, -26], [3, -26], [8, -21], [9, -10], [13, -5], [-13, -5], [-9, -10], [-8, -21]
    ] as Array<Point2D>;
    protected const LUNG_LEFT = [
        [-3, -16], [-6, -21], [-9, -19], [-13, -9], [-13, 0], [-3, -4]
    ] as Array<Point2D>;
    protected const LUNG_RIGHT = [
        [3, -16], [6, -21], [9, -19], [13, -9], [13, 0], [3, -4]
    ] as Array<Point2D>;
    protected const DROP = [[0, -27], [8, -13], [-8, -13]] as Array<Point2D>;
    protected const MOUNTAIN = [
        [-15, 0], [-4, -24], [3, -11], [6, -16], [15, 0]
    ] as Array<Point2D>;
    protected const SNOW = [[-4, -24], [0, -16], [-4, -13], [-8, -16]] as Array<Point2D>;

    // Lines from and to, the head is a circle.
    protected const RUNNER = [
        [2, -18, -2, -9], [-2, -9, 5, -5], [5, -5, 3, 1], [-2, -9, -6, -3], [-6, -3, -13, -4],
        [2, -18, -7, -16], [-7, -16, -10, -11], [2, -17, 7, -12], [7, -12, 12, -14]
    ] as Array<Array<Number> >;
    protected const ARROW_BACK = [[-15, -14], [-4, -14], [-10, -6]] as Array<Point2D>;

    protected const SHOE = [
        [-16, -19], [-12, -17], [-8, -21], [-6, -21], [2, -14], [13, -10], [16, -6], [-16, -6]
    ] as Array<Point2D>;

    protected var _accent as Number = 0;
    protected var _colored as Boolean = false;
    protected var _asleep as Boolean = false;
    // Icons are gray and darker, set while they are drawn for always-on.
    protected var _dim as Boolean = false;
    // Time and date in always-on are as bright as they can be.
    protected var _bright as Boolean = false;
    // Always-on glows green like luminous paint, otherwise its colors are those of the awake face.
    protected var _lume as Boolean = true;
    // The date in the watch's language.
    protected var _translated as Boolean = false;

    // Read once per wake-up in loadData(). Asking for the first two takes 10 and 2 ms on a watch.
    private var _device as System.DeviceSettings? = null;
    private var _activity as ActivityMonitor.Info? = null;
    protected var _is24Hour as Boolean = true;
    protected var _phoneLost as Boolean = false;
    protected var _battery as Number = 0;
    protected var _steps as Number = 0;
    protected var _condition as Number = Weather.CONDITION_UNKNOWN;
    // The next sunrise or sunset as text and in seconds since midnight.
    protected var _sun as String = "--";
    protected var _nextSun as Number? = null;
    protected var _sunRises as Boolean = false;
    protected var _daylight as Number = 0;
    // Of the second time zone, seconds east of UTC.
    protected var _zoneOffset as Number? = 0;

    function initialize() {
        WatchFace.initialize();
    }

    // As large as the screen, in 16 bit: without :alphaBlending the Forerunner 965 takes 32. It does not open the
    // settings while the hidden face holds two pictures of 32 bit, and keeps two of 16.
    protected function bitmap() as BufferedBitmap {
        return Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454),
            :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL}).get() as BufferedBitmap;
    }

    // Dark gray, lit from above. In pixels of the screen and without a canvas: with every call scaled this took more
    // than half of what a watch may compute in one go. In rows, which take a tenth of the time of circles in the
    // simulator, but only if the color is set before every row. 0x080808 is the smallest step of the display.
    protected function drawSurface(dc as Dc) as Void {
        var size = toScreen(454);
        // The ring slopes toward the center, so its lower part faces the light.
        for (var y = 0; y < size; y += 2) {
            dc.setColor((y * 20 / size + DITHER[y / 2 & 3]) / 4 * 0x080808, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, y, size, 2);
        }
        // Five discs, lighter toward the center, each from the middle up and down.
        var center = size / 2;
        var step = toScreen(10);
        for (var i = 0; i < 5; i++) {
            var color = (i + 1) * 0x080808;
            var radius = toScreen(i == 0 ? 200 : 210 - 40 * i);
            for (var y = 0; y < radius; y++) {
                var r = i == 0 ? radius : radius - DITHER[y & 3] * step;
                if (r > y) {
                    var half = Math.sqrt(r * r - y * y).toNumber();
                    dc.setColor(color, Graphics.COLOR_TRANSPARENT);
                    dc.fillRectangle(center - half, center + y, 2 * half, 1);
                    dc.setColor(color, Graphics.COLOR_TRANSPARENT);
                    dc.fillRectangle(center - half, center - 1 - y, 2 * half, 1);
                }
            }
        }
        dc.setAntiAlias(true);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawCircle(center, center, toScreen(200));
    }

    protected function loadLook() as Void {
        _accent = setting(ACCENT);
        _colored = setting(ICONS) == 1;
        _bright = setting(BRIGHTNESS) == 1;
        _lume = setting(AOD_COLOR) == 0;
        _translated = setting(DATE) == 1
            && ENGLISH_ONLY.indexOf(System.getDeviceSettings().systemLanguage) < 0;
    }

    protected function loadData() as Void {
        var settings = System.getDeviceSettings();
        _device = settings;
        _is24Hour = settings.is24Hour;
        // Out of reach. With Bluetooth switched off or without a phone the state is another one.
        var bluetooth = settings.connectionInfo[:bluetooth];
        _phoneLost = bluetooth != null && bluetooth.state == System.CONNECTION_STATE_NOT_CONNECTED;
        _battery = System.getSystemStats().battery.toNumber();

        // Once per wake-up, a field may show this time on every redraw.
        _zoneOffset = zoneOffset(setting(ZONE), Time.now());

        var activity = ActivityMonitor.getInfo();
        _activity = activity;
        var steps = activity.steps;
        _steps = steps == null ? 0 : steps;

        var clock = System.getClockTime();
        var now = clock.hour * 3600 + clock.min * 60;
        var sunrise = read(Complications.COMPLICATION_TYPE_SUNRISE) as Number?;
        var sunset = read(Complications.COMPLICATION_TYPE_SUNSET) as Number?;
        _sun = "--";
        _nextSun = null;
        _daylight = 0;
        if (sunrise != null && sunset != null) {
            // Both are seconds since local midnight; the next one counts.
            _sunRises = now < sunrise || now >= sunset;
            // Empty at night.
            if (sunset > sunrise && now < sunset) {
                _daylight = 100 * (now - sunrise) / (sunset - sunrise);
            }
            var next = _sunRises ? sunrise : sunset;
            _nextSun = next;
            _sun = hourText(next / 3600) + ":" + (next / 60 % 60).format("%02d");
        }
    }

    // In percent, more than 100 beyond a goal.
    protected function percentOf(type as Number) as Number {
        var activity = _activity as ActivityMonitor.Info;
        switch (type) {
            case EMPTY:
                return 0;
            case Complications.COMPLICATION_TYPE_BATTERY:
                return _battery;
            case Complications.COMPLICATION_TYPE_SUNRISE:
                return _daylight;
            case Complications.COMPLICATION_TYPE_STEPS:
                return percent(_steps, activity.stepGoal);
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED:
                // The Forerunner 70 and the vivoactive 6 have no barometer.
                return activity has :floorsClimbed ? percent(activity.floorsClimbed, activity.floorsClimbedGoal) : 0;
            case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES:
                var minutes = activity.activeMinutesWeek;
                return percent(minutes == null ? null : minutes.total, activity.activeMinutesWeekGoal);
        }
        // Body Battery, sleep score and stress run from 0 to 100.
        var value = read(type);
        return value instanceof Number ? value : 0;
    }

    protected function fieldValue(type as Number) as String {
        if (type == Complications.COMPLICATION_TYPE_HEART_RATE) {
            return pulse();
        }
        if (type == TIME) {
            var clock = System.getClockTime();
            return hourText(clock.hour) + ":" + clock.min.format("%02d");
        }
        if (type == ZONE_TIME) {
            var offset = _zoneOffset;
            if (offset == null) {
                return "--";
            }
            var there = Gregorian.utcInfo(new Time.Moment(Time.now().value() + offset), Time.FORMAT_SHORT);
            return there.hour.format("%02d") + ":" + there.min.format("%02d");
        }
        if (type == WEEK) {
            return "W" + week(Time.now());
        }
        if (type == Complications.COMPLICATION_TYPE_SUNRISE) {
            return _sun;
        }
        if (type == Complications.COMPLICATION_TYPE_STEPS) {
            return shorten(_steps);
        }
        if (type == Complications.COMPLICATION_TYPE_BATTERY) {
            return _battery + "%";
        }
        if (type == EMPTY) {
            return "";
        }
        if (type == RAIN) {
            var weather = Weather.getCurrentConditions();
            var chance = weather == null ? null : weather.precipitationChance;
            return chance == null ? "--" : chance + "%";
        }
        if (type == Complications.COMPLICATION_TYPE_RECOVERY_TIME) {
            var hours = (_activity as ActivityMonitor.Info).timeToRecovery;
            return hours == null ? "--" : hours + "h";
        }
        // Garmin delivers metric values only.
        var settings = _device as System.DeviceSettings;
        var value = read(type);
        var unit = "";
        if (type == Complications.COMPLICATION_TYPE_CURRENT_WEATHER) {
            _condition = value == null ? Weather.CONDITION_UNKNOWN : value as Number;
            value = read(Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE);
            unit = "°";
            if (value != null && settings.temperatureUnits == System.UNIT_STATUTE) {
                value = value as Float * 1.8 + 32;
            }
        } else if (type == Complications.COMPLICATION_TYPE_ALTITUDE && value != null
                && settings.elevationUnits == System.UNIT_STATUTE) {
            value = value as Float / 0.3048;
        }
        if (value == null) {
            return "--";
        }
        if (type == Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE) {
            var unitLength = settings.distanceUnits == System.UNIT_STATUTE ? 1609.344 : 1000.0;
            return (value as Float / unitLength).format("%.1f");
        }
        return value instanceof String ? value : shorten(Math.round(value).toNumber()) + unit;
    }

    protected function hourText(hour as Number) as String {
        return _is24Hour ? hour.format("%02d") : ((hour + 11) % 12 + 1).toString();
    }

    protected function read(type as Number) as Complications.Value? {
        var complication = complicationOf(type);
        return complication == null ? null : complication.value;
    }

    // The live value, read on every redraw.
    protected function pulse() as String {
        var activity = Activity.getActivityInfo();
        var pulse = (activity == null ? null : activity.currentHeartRate) as Number?;
        if (pulse == null) {
            // Garmin's own field may still have one.
            pulse = read(Complications.COMPLICATION_TYPE_HEART_RATE) as Number?;
        }
        return pulse == null ? "--" : pulse.toString();
    }

    protected function dayName(today as Gregorian.Info) as String {
        return (_translated ? capitals(Gregorian.info(Time.now(), Time.FORMAT_MEDIUM).day_of_week as String, 4)
            : DAYS[today.day_of_week as Number - 1]) + " ";
    }

    // The color, or red for a low battery.
    protected function alert(type as Number, color as Number) as Number {
        return type == Complications.COMPLICATION_TYPE_BATTERY && _battery < 20 ? shade(0xFF5A5F) : color;
    }

    // A phone, crossed out. x is its center, y its lower edge, on black.
    protected function drawPhoneLost(dc as Canvas, x as Number, y as Number) as Void {
        dc.setColor(ICON, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x - 8, y - 27, 16, 27, 3);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - 5, y - 23, 10, 17);
        dc.setPenWidth(8);
        dc.drawLine(x - 12, y - 3, x + 12, y - 24);
        dc.setColor(ICON, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawLine(x - 12, y - 3, x + 12, y - 24);
    }

    // x is the icon's center, y the text baseline.
    protected function drawIcon(dc as Canvas, x as Number, y as Number, type as Number) as Void {
        dc.setColor(shade(ICON), Graphics.COLOR_TRANSPARENT);
        switch (type) {
            case Complications.COMPLICATION_TYPE_CURRENT_WEATHER:
                drawWeather(dc, x, y);
                break;
            case RAIN:
                tint(dc, 0x5CC4FF, ICON);
                // An umbrella.
                dc.setClip(x - 14, y - 27, 28, 13);
                dc.fillCircle(x, y - 14, 13);
                dc.clearClip();
                dc.setPenWidth(3);
                dc.drawLine(x, y - 15, x, y - 2);
                dc.drawArc(x - 4, y - 3, 4, Graphics.ARC_CLOCKWISE, 0, 180);
                break;
            case Complications.COMPLICATION_TYPE_RECOVERY_TIME:
                tint(dc, 0xA8E34B, ICON);
                // A clock running backwards: the time that is left.
                dc.setPenWidth(3);
                dc.drawArc(x + 2, y - 13, 12, Graphics.ARC_CLOCKWISE, 130, 180);
                polygon(dc, x, y, ARROW_BACK);
                dc.drawLine(x + 2, y - 20, x + 2, y - 12);
                dc.drawLine(x + 2, y - 12, x + 8, y - 10);
                break;
            case Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE:
                tint(dc, 0xA8E34B, ICON);
                dc.fillCircle(x + 5, y - 24, 4);
                dc.setPenWidth(4);
                for (var i = 0; i < RUNNER.size(); i++) {
                    dc.drawLine(x + RUNNER[i][0], y + RUNNER[i][1], x + RUNNER[i][2], y + RUNNER[i][3]);
                }
                break;
            case Complications.COMPLICATION_TYPE_SUNRISE:
                tint(dc, 0xFFB020, ICON);
                polygon(dc, x, y, _sunRises ? ARROW_UP : ARROW_DOWN);
                dc.fillRectangle(x - 15, y - 3, 30, 3);
                dc.setClip(x - 15, y - 18, 30, 13);
                dc.fillCircle(x, y - 5, 10);
                dc.clearClip();
                break;
            case Complications.COMPLICATION_TYPE_HEART_RATE:
                tint(dc, 0xFF5A5F, ICON);
                dc.fillCircle(x - 7, y - 18, 8);
                dc.fillCircle(x + 7, y - 18, 8);
                polygon(dc, x, y, HEART);
                break;
            case Complications.COMPLICATION_TYPE_CALORIES:
                tint(dc, 0xFF8A3D, ICON);
                polygon(dc, x, y, FLAME);
                break;
            case Complications.COMPLICATION_TYPE_BODY_BATTERY:
                tint(dc, 0x5CC4FF, ICON);
                dc.fillCircle(x, y - 22, 5);
                dc.fillRoundedRectangle(x - 10, y - 16, 20, 18, 6);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y - 8, BOLT);
                break;
            case SLEEP_SCORE:
                tint(dc, 0xB79BFF, ICON);
                // A bed.
                dc.fillRectangle(x - 15, y - 23, 3, 23);
                dc.fillRectangle(x + 12, y - 9, 3, 9);
                dc.fillRectangle(x - 15, y - 9, 30, 4);
                dc.fillCircle(x - 7, y - 14, 4);
                dc.fillRoundedRectangle(x - 1, y - 18, 16, 8, 3);
                break;
            case Complications.COMPLICATION_TYPE_STRESS:
                tint(dc, 0xFFB020, ICON);
                // A tense face.
                dc.fillCircle(x, y - 12, 13);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x - 5, y - 16, 2);
                dc.fillCircle(x + 5, y - 16, 2);
                dc.setPenWidth(2);
                dc.drawLine(x - 7, y - 5, x - 3, y - 9);
                dc.drawLine(x - 3, y - 9, x, y - 5);
                dc.drawLine(x, y - 5, x + 3, y - 9);
                dc.drawLine(x + 3, y - 9, x + 7, y - 5);
                break;
            case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES:
                tint(dc, 0xA8E34B, ICON);
                dc.fillRectangle(x - 4, y - 27, 8, 3);
                dc.setPenWidth(3);
                dc.drawCircle(x, y - 11, 11);
                dc.drawLine(x, y - 11, x, y - 18);
                dc.drawLine(x, y - 11, x + 5, y - 11);
                break;
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED:
                tint(dc, 0xB79BFF, ICON);
                polygon(dc, x, y, STAIRS);
                break;
            case Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT:
                tint(dc, 0xFFB020, ICON);
                polygon(dc, x, y, BELL);
                dc.fillCircle(x, y - 2, 3);
                break;
            case Complications.COMPLICATION_TYPE_CALENDAR_EVENTS:
            case WEEK:
                tint(dc, 0x5CC4FF, ICON);
                dc.fillRectangle(x - 8, y - 27, 3, 5);
                dc.fillRectangle(x + 5, y - 27, 3, 5);
                dc.fillRoundedRectangle(x - 13, y - 24, 26, 25, 4);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x - 10, y - 17, 20, 2);
                // One day or one week is marked.
                if (type == WEEK) {
                    dc.fillRectangle(x - 9, y - 11, 18, 6);
                } else {
                    dc.fillRectangle(x + 2, y - 10, 6, 6);
                }
                break;
            case ZONE_TIME:
                tint(dc, 0x5CC4FF, ICON);
                // A globe.
                dc.setPenWidth(2);
                dc.drawCircle(x, y - 13, 12);
                dc.drawLine(x, y - 25, x, y - 1);
                dc.drawLine(x - 12, y - 13, x + 12, y - 13);
                dc.drawArc(x - 12, y - 13, 17, Graphics.ARC_COUNTER_CLOCKWISE, 315, 45);
                dc.drawArc(x + 12, y - 13, 17, Graphics.ARC_COUNTER_CLOCKWISE, 135, 225);
                break;
            case Complications.COMPLICATION_TYPE_VO2MAX_RUN:
                tint(dc, 0xA8E34B, ICON);
                // A gauge.
                dc.setPenWidth(5);
                dc.drawArc(x, y - 9, 12, Graphics.ARC_CLOCKWISE, 210, 330);
                dc.setPenWidth(3);
                dc.drawLine(x, y - 9, x + 5, y - 16);
                dc.fillCircle(x, y - 9, 3);
                break;
            case Complications.COMPLICATION_TYPE_RESPIRATION_RATE:
                tint(dc, 0x5CC4FF, ICON);
                dc.fillRectangle(x - 1, y - 27, 3, 13);
                polygon(dc, x, y, LUNG_LEFT);
                polygon(dc, x, y, LUNG_RIGHT);
                break;
            case Complications.COMPLICATION_TYPE_PULSE_OX:
                tint(dc, 0xFF5A5F, ICON);
                dc.fillCircle(x, y - 9, 9);
                polygon(dc, x, y, DROP);
                break;
            case Complications.COMPLICATION_TYPE_ALTITUDE:
                dc.setColor(shade(ICON_DIM), Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, MOUNTAIN);
                dc.setColor(shade(ICON), Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, SNOW);
                break;
            case Complications.COMPLICATION_TYPE_STEPS:
                tint(dc, _accent, ICON);
                polygon(dc, x, y, SHOE);
                dc.fillRectangle(x - 16, y - 4, 32, 4);
                break;
            case Complications.COMPLICATION_TYPE_BATTERY:
                if (_battery < 20) {
                    dc.setColor(shade(0xFF5A5F), Graphics.COLOR_TRANSPARENT);
                }
                dc.fillRoundedRectangle(x - 16, y - 21, 28, 16, 4);
                dc.fillRectangle(x + 14, y - 16, 3, 6);
                break;
        }
    }

    protected function polygon(dc as Canvas, x as Number, y as Number, points as Array<Point2D>) as Void {
        var transform = new Graphics.AffineTransform();
        transform.translate(x.toFloat(), y.toFloat());
        dc.fillPolygon(transform.transformPoints(points));
    }

    protected function tint(dc as Canvas, color as Number, neutral as Number) as Void {
        dc.setColor(_colored && !_dim ? color : shade(neutral), Graphics.COLOR_TRANSPARENT);
    }

    protected function shade(color as Number) as Number {
        return _dim ? mix(color, 0x000000, 30) : color;
    }

    // The time or the hands in always-on, color is theirs while awake.
    protected function glow(color as Number) as Number {
        if (_lume) {
            return _bright ? GLOW : NIGHT;
        }
        // As much darker as NIGHT is than GLOW.
        return _bright ? color : mix(color, 0x000000, 42);
    }

    protected function drawWeather(dc as Canvas, x as Number, y as Number) as Void {
        // What falls from the cloud: 1 lightning, 2 snow, 3 rain.
        var fall = 0;
        switch (_condition) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_FAIR:
                if (_sunRises) {
                    // The next event is the sunrise, so it is night.
                    polygon(dc, x, y, MOON);
                } else {
                    tint(dc, 0xFFB020, ICON);
                    dc.fillCircle(x, y - 12, 11);
                }
                return;
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_THIN_CLOUDS:
                tint(dc, _sunRises ? ICON_DIM : 0xFFB020, ICON_DIM);
                dc.fillCircle(x + 8, y - 20, 8);
                break;
            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_CHANCE_OF_THUNDERSTORMS:
                fall = 1;
                break;
            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
            case Weather.CONDITION_CHANCE_OF_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW:
            case Weather.CONDITION_FLURRIES:
            case Weather.CONDITION_ICE_SNOW:
            case Weather.CONDITION_WINTRY_MIX:
            case Weather.CONDITION_RAIN_SNOW:
            case Weather.CONDITION_LIGHT_RAIN_SNOW:
            case Weather.CONDITION_HEAVY_RAIN_SNOW:
            case Weather.CONDITION_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW:
                fall = 2;
                break;
            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_DRIZZLE:
            case Weather.CONDITION_SHOWERS:
            case Weather.CONDITION_LIGHT_SHOWERS:
            case Weather.CONDITION_HEAVY_SHOWERS:
            case Weather.CONDITION_SCATTERED_SHOWERS:
            case Weather.CONDITION_CHANCE_OF_SHOWERS:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN:
            case Weather.CONDITION_UNKNOWN_PRECIPITATION:
            case Weather.CONDITION_FREEZING_RAIN:
            case Weather.CONDITION_SLEET:
            case Weather.CONDITION_HAIL:
                fall = 3;
                break;
        }

        // Everything else is a plain cloud.
        dc.setColor(shade(ICON), Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - 9, y - 10, 6);
        dc.fillCircle(x, y - 15, 9);
        dc.fillCircle(x + 10, y - 10, 6);
        dc.fillRectangle(x - 9, y - 12, 19, 8);

        if (fall != 0) {
            tint(dc, fall == 1 ? 0xFFB020 : (fall == 2 ? 0xEEF1F3 : 0x5CC4FF), ICON);
            if (fall == 1) {
                polygon(dc, x, y, BOLT);
            } else if (fall == 2) {
                dc.fillCircle(x - 7, y + 2, 2);
                dc.fillCircle(x + 8, y + 2, 2);
                dc.fillCircle(x, y + 6, 2);
            } else {
                dc.fillRectangle(x - 8, y - 1, 3, 7);
                dc.fillRectangle(x - 1, y - 1, 3, 9);
                dc.fillRectangle(x + 6, y - 1, 3, 7);
            }
        }
    }
}

// percent of color b in color a
function mix(a as Number, b as Number, percent as Number) as Number {
    var color = 0;
    for (var shift = 0; shift < 24; shift += 8) {
        var from = a >> shift & 0xFF;
        color |= (from + ((b >> shift & 0xFF) - from) * percent / 100) << shift;
    }
    return color;
}

function percent(value as Number?, goal as Number?) as Number {
    return value == null || goal == null || goal == 0 ? 0 : 100 * value / goal;
}

// 12840 is 12.8k, rounded down: five digits would touch the next icon, and a goal never shows early.
function shorten(value as Number) as String {
    return value < 10000 ? value.toString() : value / 1000 + "." + value / 100 % 10 + "k";
}

// The ISO week, which is the one of its Thursday.
function week(now as Moment) as Number {
    var today = Gregorian.info(now, Time.FORMAT_SHORT);
    // Counted in UTC, where every day has 24 hours.
    var thursday = Gregorian.moment({:year => today.year, :month => today.month as Number,
        :day => today.day, :hour => 0}).add(new Time.Duration((3 - (today.day_of_week as Number + 5) % 7) * 86400));
    var newYear = Gregorian.moment({:year => Gregorian.utcInfo(thursday, Time.FORMAT_SHORT).year, :month => 1,
        :day => 1, :hour => 0});
    return thursday.subtract(newYear).value() / 604800 + 1;
}

// Garmin's names may end with a dot or be written out. Only long ones are cut to three letters: Paz and Pazt or
// juuni and juuli would be the same.
function capitals(name as String, limit as Number) as String {
    var dot = name.find(".");
    if (dot != null) {
        name = name.substring(0, dot) as String;
    }
    return (name.length() > limit ? name.substring(0, 3) as String : name).toUpper();
}

function font(face as String, size as Number) as VectorFont {
    return Graphics.getVectorFont({:face => face, :size => toScreen(size)}) as VectorFont;
}
