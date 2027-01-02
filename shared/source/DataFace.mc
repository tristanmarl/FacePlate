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

// What a face knows, its surface and how its icons look. The same file in TimeFirst and TimeFirst Pilot.
class DataFace extends WatchUi.WatchFace {
    protected const WHITE = 0xEEF1F3;
    // Gray icons. ICON_DIM in Look.mc is for the parts of them that stand back.
    protected const ICON = 0xB8C0C7;
    protected const AMBER = 0xFFB020;

    // English whatever the watch's language is, unless the setting DATE says otherwise.
    protected const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;

    // Outlines of the field icons as x1, y1, x2, y2, ..., relative to the icon's center and the text baseline.
    private const FLAME = [
        1, -26, 2.8, -22, 5.9, -18.4, 8.7, -14.6, 10, -10, 8.7, -5.3, 5, -1.8, 0, -0.5, -5, -1.8, -8.7, -5.3,
        -10, -10, -9.4, -13.7, -7.9, -16.7, -6, -19, -5.2, -16.5, -3.8, -15, -2, -14.5, -1.8, -17.6, -1.2, -20.4,
        -0.3, -23.1, 1, -26
    ] as Array<Numeric>;
    private const SHOE = [
        -14.5, -19, -12.6, -17.7, -10.6, -17.5, -8.7, -18.4, -7, -20.5, 2, -13.5, 11, -10.5, 13.2, -9.2, 14.3, -7.6,
        14.5, -6, -14.5, -6, -14.5, -19
    ] as Array<Numeric>;
    private const BELL_RIGHT = [-11.5, -6, 11.5, -6, 10, -8, 9, -10, 8.5, -13, 8.5, -16] as Array<Numeric>;
    private const BELL_LEFT = [-8.5, -16, -8.5, -13, -9, -10, -10, -8, -11.5, -6] as Array<Numeric>;
    private const MOON = [
        3, -23, -3, -23, -7, -20, -10, -16, -11, -10, -9, -5, -5, -2, 1, -1, 6, -3, 10, -6, 11, -8, 6, -6, 1, -8,
        -2, -11, -4, -16, -3, -20, 3, -23
    ] as Array<Numeric>;
    private const BOLT = [2, -2, -4, 4, 0, 4, -2, 9, 5, 2, 1, 2, 2, -2] as Array<Numeric>;
    private const STAIRS = [
        -13, -1.5, -7, -1.5, -7, -8.5, 0, -8.5, 0, -15.5, 7, -15.5, 7, -22.5, 13, -22.5
    ] as Array<Numeric>;
    private const LUNG_LEFT = [-3, -16, -6, -21, -9, -19, -13, -9, -13, 0, -3, -4, -3, -16] as Array<Numeric>;
    private const LUNG_RIGHT = [3, -16, 6, -21, 9, -19, 13, -9, 13, 0, 3, -4, 3, -16] as Array<Numeric>;
    private const MOUNTAIN = [-15, -1.5, -4, -24, 3, -11, 6, -16, 15, -1.5, -15, -1.5] as Array<Numeric>;
    private const SNOW = [-8, -16, -4, -13, 0, -16] as Array<Numeric>;
    // Lines from and to, the head is a circle.
    private const RUNNER = [
        [2, -18, -2, -9], [-2, -9, 5, -5], [5, -5, 3, 0], [-2, -9, -6, -3], [-6, -3, -13, -4],
        [2, -18, -7, -16], [-7, -16, -10, -11], [2, -17, 7, -12], [7, -12, 12, -14]
    ] as Array<Array<Number> >;
    private const BIKE = [-9, -6.5, -4.5, -16.5, 5.5, -16.5, -0.5, -6.5, -9, -6.5] as Array<Numeric>;

    protected var _accent as Number = 0;
    protected var _colored as Boolean = false;
    protected var _asleep as Boolean = false;
    // Asleep without having been told, see followScreen().
    private var _untold as Boolean = false;
    // Icons are gray and darker, set while they are drawn for always-on.
    protected var _dim as Boolean = false;
    // One color for the next icon, whatever the setting ICONS says.
    protected var _ink as Number? = null;
    // Always-on is brighter.
    protected var _bright as Boolean = false;
    // The date in the watch's language.
    protected var _translated as Boolean = false;

    // Read once per wake-up in loadData(). Asking for the first two takes 10 and 2 ms on a watch.
    private var _device as System.DeviceSettings? = null;
    protected var _activity as ActivityMonitor.Info? = null;
    protected var _is24Hour as Boolean = true;
    protected var _phoneLost as Boolean = false;
    protected var _battery as Number = 0;
    protected var _batteryDays as Float? = null;
    protected var _steps as Number = 0;
    protected var _condition as Number = Weather.CONDITION_UNKNOWN;
    // The next sunrise or sunset as text and in seconds since midnight.
    protected var _sun as String = "--";
    protected var _nextSun as Number? = null;
    protected var _sunRises as Boolean = false;
    protected var _daylight as Number = 0;
    // Of the second time zone, seconds east of UTC.
    protected var _zoneOffset as Number? = 0;
    // Where the wind comes from in degrees, read with its speed.
    protected var _windBearing as Number? = null;

    function initialize() {
        WatchFace.initialize();
    }

    protected function screenIsDim() as Boolean {
        return System has :getDisplayMode && System.getDisplayMode() != System.DISPLAY_MODE_HIGH_POWER;
    }

    // First in every redraw. Some AMOLED watches dim the screen without onEnterSleep(), for example when the face comes
    // back from a notification. The whole bright face would then trip the burn-in protection, and always-on stays off.
    // Only what was found out here is taken back here: the settings show always-on on a bright screen.
    protected function followScreen() as Void {
        var dim = screenIsDim();
        if (dim && !_asleep) {
            onEnterSleep();
            _untold = true;
        } else if (!dim && _untold) {
            if (_asleep) {
                onExitSleep();
            }
            _untold = false;
        }
    }

    // As large as the screen, in 16 bit: without :alphaBlending the Forerunner 965 takes 32. It does not open the
    // settings while the hidden face holds two pictures of 32 bit, and keeps two of 16.
    protected function bitmap() as BufferedBitmap {
        return Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454),
            :alphaBlending => Graphics.ALPHA_BLENDING_PARTIAL}).get() as BufferedBitmap;
    }

    // Matte dark gray.
    protected function drawSurface(dc as Canvas) as Void {
        dc.setColor(DIAL, DIAL);
        dc.clear();
    }

    protected function loadLook() as Void {
        _accent = setting(ACCENT);
        _colored = setting(ICONS) == 1;
        _bright = setting(BRIGHTNESS) == 1;
        _translated = setting(DATE) == 1 && dateTranslates();
    }

    protected function loadData() as Void {
        var settings = System.getDeviceSettings();
        _device = settings;
        _is24Hour = settings.is24Hour;
        // Out of reach. With Bluetooth switched off or without a phone the state is another one.
        var bluetooth = settings.connectionInfo[:bluetooth];
        _phoneLost = bluetooth != null && bluetooth.state == System.CONNECTION_STATE_NOT_CONNECTED;
        var stats = System.getSystemStats();
        _battery = stats.battery.toNumber();
        _batteryDays = stats.batteryInDays;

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
            var event = sunEvent(now, sunrise, sunset);
            var next = event[0];
            _nextSun = next;
            _sunRises = event[1] == 1;
            _daylight = event[2];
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
        // Body Battery, sleep score, stress and solar input run from 0 to 100.
        var value = read(type);
        return value instanceof Number && value >= 0 ? value : 0;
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
        if (type == BATTERY_DAYS) {
            return batteryDays(_batteryDays);
        }
        if (type == Complications.COMPLICATION_TYPE_SOLAR_INPUT) {
            var solar = read(type);
            return solar instanceof Number && solar >= 0 ? solar + "%" : "--";
        }
        if (type == EMPTY) {
            return "";
        }
        if (type == RAIN || type == UV || type == WIND || type == HIGH_LOW) {
            return weatherValue(type);
        }
        if (type == Complications.COMPLICATION_TYPE_RECOVERY_TIME) {
            // The Venu 3 and the vivoactive 5 have none.
            var activity = _activity as ActivityMonitor.Info;
            var hours = activity has :timeToRecovery ? activity.timeToRecovery : null;
            return hours == null ? "--" : hours + "h";
        }
        // Garmin delivers metric values only.
        var settings = _device as System.DeviceSettings;
        var value = read(type);
        if (type == Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE) {
            return pressureText(value instanceof Float || value instanceof Number ? value : null,
                settings.temperatureUnits == System.UNIT_STATUTE);
        }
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
        var unitLength = settings.distanceUnits == System.UNIT_STATUTE ? 1609.344 : 1000.0;
        if (type == Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE) {
            return (value as Float / unitLength).format("%.1f");
        }
        if (type == Complications.COMPLICATION_TYPE_WEEKLY_BIKE_DISTANCE) {
            return Math.round(value as Float / unitLength).toNumber().toString();
        }
        return value instanceof String ? value : shorten(Math.round(value).toNumber()) + unit;
    }

    protected function conditions() as Weather.CurrentConditions? {
        return Weather.getCurrentConditions();
    }

    // What has no complication comes from the weather itself.
    private function weatherValue(type as Number) as String {
        var now = conditions();
        var settings = _device as System.DeviceSettings;
        if (type == WIND) {
            var speed = now == null ? null : now.windSpeed;
            _windBearing = now == null || speed == null ? null : now.windBearing;
            // Meters per second.
            var factor = settings.distanceUnits == System.UNIT_STATUTE ? 2.23694 : 3.6;
            return speed == null ? "--" : Math.round(speed * factor).toNumber().toString();
        }
        if (now == null) {
            return "--";
        }
        if (type == HIGH_LOW) {
            return highLow(now.highTemperature, now.lowTemperature,
                settings.temperatureUnits == System.UNIT_STATUTE);
        }
        if (type == UV) {
            var index = now.uvIndex;
            return index == null ? "--" : Math.round(index).toNumber().toString();
        }
        var chance = now.precipitationChance;
        return chance == null ? "--" : chance + "%";
    }

    // The wind has an arrow before its number.
    protected function valueWidth(dc as Canvas, type as Number, value as String, font as FontType) as Number {
        return dc.getTextWidthInPixels(value, font) + (type == WIND && _windBearing != null ? 24 : 0);
    }

    // Draws it in the current color, x is its left edge and y its middle. Returns the room it took, the number follows
    // there.
    protected function drawArrow(dc as Canvas, x as Number, y as Number, type as Number) as Number {
        var bearing = _windBearing;
        if (type != WIND || bearing == null) {
            return 0;
        }
        // It points where the wind blows to.
        var angle = (bearing + 180) * Math.PI / 180;
        var sin = Math.sin(angle).toFloat();
        var cos = Math.cos(angle).toFloat();
        var middle = x + 9;
        var tipX = middle + 9 * sin;
        var tipY = y - 9 * cos;
        dc.setPenWidth(3);
        dc.drawLine(middle - 9 * sin, y + 9 * cos, tipX, tipY);
        dc.drawLine(middle - 6 * cos + 3 * sin, y - 6 * sin - 3 * cos, tipX, tipY);
        dc.drawLine(middle + 6 * cos + 3 * sin, y + 6 * sin - 3 * cos, tipX, tipY);
        return 24;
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
        return (type == Complications.COMPLICATION_TYPE_BATTERY || type == BATTERY_DAYS) && _battery < 20
            ? shade(0xFF5A5F) : color;
    }

    // A phone, crossed out. x is its center, y its lower edge.
    protected function drawPhoneLost(dc as Canvas, x as Number, y as Number) as Void {
        dc.setColor(ICON, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawRoundedRectangle(x - 7, y - 26, 14, 25, 3);
        dc.drawLine(x - 12, y - 3, x + 12, y - 24);
    }

    // x is the icon's center, y the text baseline. All are outlines, outlineWidth() has their widths.
    protected function drawIcon(dc as Canvas, x as Number, y as Number, type as Number) as Void {
        var ink = _ink;
        dc.setColor(ink == null ? shade(ICON) : ink, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        switch (type) {
            case Complications.COMPLICATION_TYPE_CURRENT_WEATHER:
                drawWeather(dc, x, y);
                break;
            case RAIN:
                tint(dc, 0x5CC4FF, ICON);
                // An umbrella.
                dc.drawArc(x, y - 13, 12, Graphics.ARC_CLOCKWISE, 180, 0);
                dc.drawLine(x - 12, y - 13, x + 12, y - 13);
                dc.drawLine(x, y - 13, x, y - 4);
                dc.drawArc(x - 4, y - 4, 4, Graphics.ARC_CLOCKWISE, 0, 180);
                break;
            case UV:
                tint(dc, AMBER, ICON);
                // A sun above its name.
                dc.drawArc(x, y - 13, 10, Graphics.ARC_CLOCKWISE, 180, 0);
                dc.drawLine(x, y - 29, x, y - 27);
                dc.drawLine(x - 11, y - 24, x - 10, y - 23);
                dc.drawLine(x + 11, y - 24, x + 10, y - 23);
                dc.drawLine(x - 16, y - 14, x - 14, y - 14);
                dc.drawLine(x + 16, y - 14, x + 14, y - 14);
                dc.setPenWidth(2);
                dc.drawLine(x - 9, y - 8, x - 9, y - 4);
                dc.drawArc(x - 6, y - 4, 3, Graphics.ARC_COUNTER_CLOCKWISE, 180, 0);
                dc.drawLine(x - 3, y - 4, x - 3, y - 8);
                dc.drawLine(x + 2, y - 8, x + 6, y);
                dc.drawLine(x + 6, y, x + 9, y - 8);
                break;
            case WIND:
                tint(dc, 0x5CC4FF, ICON);
                dc.drawLine(x - 14, y - 16, x + 4, y - 16);
                dc.drawArc(x + 4, y - 20, 4, Graphics.ARC_COUNTER_CLOCKWISE, 270, 160);
                dc.drawLine(x - 14, y - 10, x + 10, y - 10);
                dc.drawArc(x + 10, y - 6, 4, Graphics.ARC_CLOCKWISE, 90, 206);
                dc.drawLine(x - 10, y - 4, x - 1, y - 4);
                break;
            case HIGH_LOW:
                tint(dc, 0xFF5A5F, ICON);
                // A thermometer, up and down.
                dc.drawArc(x - 6, y - 21, 4, Graphics.ARC_CLOCKWISE, 180, 0);
                dc.drawLine(x - 10, y - 21, x - 10, y - 10);
                dc.drawLine(x - 2, y - 21, x - 2, y - 10);
                dc.drawArc(x - 6, y - 5, 6, Graphics.ARC_CLOCKWISE, 52, 128);
                line(dc, x, y, [8, -24, 8, -16] as Array<Numeric>);
                line(dc, x, y, [4.5, -20.5, 8, -24, 11.5, -20.5] as Array<Numeric>);
                line(dc, x, y, [8, -10, 8, -2] as Array<Numeric>);
                line(dc, x, y, [4.5, -5, 8, -1.5, 11.5, -5] as Array<Numeric>);
                break;
            case Complications.COMPLICATION_TYPE_RECOVERY_TIME:
                tint(dc, 0xA8E34B, ICON);
                // A clock running backwards: the time that is left.
                dc.drawArc(x + 2, y - 13, 12, Graphics.ARC_CLOCKWISE, 152, 193);
                line(dc, x, y, [-10, -24.5, -9, -18, -2.5, -18.5] as Array<Numeric>);
                line(dc, x, y, [2, -19.5, 2, -12.5, 7, -10] as Array<Numeric>);
                break;
            case Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE:
                tint(dc, 0xA8E34B, ICON);
                dc.drawCircle(x + 5, y - 24, 3);
                for (var i = 0; i < RUNNER.size(); i++) {
                    dc.drawLine(x + RUNNER[i][0], y + RUNNER[i][1], x + RUNNER[i][2], y + RUNNER[i][3]);
                }
                break;
            case Complications.COMPLICATION_TYPE_WEEKLY_BIKE_DISTANCE:
                tint(dc, 0xA8E34B, ICON);
                dc.drawCircle(x - 9, y - 6, 6);
                dc.drawCircle(x + 9, y - 6, 6);
                line(dc, x, y, BIKE);
                line(dc, x, y, [-4.5, -16.5, -0.5, -6.5] as Array<Numeric>);
                line(dc, x, y, [-6, -20, -2, -20] as Array<Numeric>);
                line(dc, x, y, [9, -6.5, 4.5, -20.5, 8.5, -20.5] as Array<Numeric>);
                break;
            case Complications.COMPLICATION_TYPE_SUNRISE:
                tint(dc, AMBER, ICON);
                dc.drawLine(x - 14, y - 2, x + 14, y - 2);
                dc.drawArc(x, y - 7, 9, Graphics.ARC_CLOCKWISE, 180, 0);
                if (_sunRises) {
                    line(dc, x, y, [0, -20, 0, -26.5] as Array<Numeric>);
                    line(dc, x, y, [-4, -23, 0, -26.5, 4, -23] as Array<Numeric>);
                } else {
                    line(dc, x, y, [0, -27, 0, -20.5] as Array<Numeric>);
                    line(dc, x, y, [-4, -24, 0, -20.5, 4, -24] as Array<Numeric>);
                }
                break;
            case Complications.COMPLICATION_TYPE_HEART_RATE:
                tint(dc, 0xFF5A5F, ICON);
                dc.drawArc(x - 5, y - 16, 8, Graphics.ARC_CLOCKWISE, 203, 46);
                dc.drawArc(x + 5, y - 16, 8, Graphics.ARC_CLOCKWISE, 134, 337);
                line(dc, x, y, [-12, -13, 0, -1, 12, -13] as Array<Numeric>);
                break;
            case Complications.COMPLICATION_TYPE_CALORIES:
                tint(dc, 0xFF8A3D, ICON);
                line(dc, x, y, FLAME);
                break;
            case Complications.COMPLICATION_TYPE_BODY_BATTERY:
                tint(dc, 0x5CC4FF, ICON);
                dc.drawCircle(x, y - 23, 4);
                dc.drawArc(x - 2, y - 5, 9, Graphics.ARC_CLOCKWISE, 180, 90);
                dc.drawLine(x - 2, y - 14, x + 2, y - 14);
                dc.drawArc(x + 2, y - 5, 9, Graphics.ARC_CLOCKWISE, 90, 0);
                line(dc, x, y, [-11, -5, -11, 0, 11, 0, 11, -5] as Array<Numeric>);
                dc.setPenWidth(2);
                line(dc, x, y, [1.5, -11, -2.5, -6.5, 2.5, -6.5, -1.5, -2.5] as Array<Numeric>);
                break;
            case SLEEP_SCORE:
                tint(dc, 0xB79BFF, ICON);
                // A bed.
                dc.drawLine(x - 14, y - 23, x - 14, y);
                line(dc, x, y, [-14, -6, 14, -6, 14, 0] as Array<Numeric>);
                dc.drawCircle(x - 7, y - 13, 3);
                dc.drawRoundedRectangle(x - 1, y - 17, 15, 8, 3);
                break;
            case Complications.COMPLICATION_TYPE_STRESS:
                tint(dc, AMBER, ICON);
                // A tense face.
                dc.drawCircle(x, y - 12, 12);
                dc.fillCircle(x - 4, y - 15, 2);
                dc.fillCircle(x + 4, y - 15, 2);
                dc.setPenWidth(2);
                line(dc, x, y, [-5.5, -6.5, -2, -9.5, 2, -6.5, 5.5, -9.5] as Array<Numeric>);
                break;
            case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES:
                tint(dc, 0xA8E34B, ICON);
                dc.drawLine(x - 3, y - 26, x + 3, y - 26);
                dc.drawCircle(x, y - 11, 11);
                dc.drawLine(x, y - 11, x, y - 18);
                dc.drawLine(x, y - 11, x + 5, y - 11);
                break;
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED:
                tint(dc, 0xB79BFF, ICON);
                line(dc, x, y, STAIRS);
                break;
            case Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT:
                tint(dc, AMBER, ICON);
                line(dc, x, y, BELL_RIGHT);
                dc.drawArc(x, y - 16, 9, Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
                line(dc, x, y, BELL_LEFT);
                dc.drawLine(x - 2, y - 1, x + 2, y - 1);
                break;
            case Complications.COMPLICATION_TYPE_CALENDAR_EVENTS:
            case WEEK:
                tint(dc, 0x5CC4FF, ICON);
                dc.drawRoundedRectangle(x - 12, y - 23, 25, 23, 4);
                dc.drawLine(x - 6, y - 27, x - 6, y - 22);
                dc.drawLine(x + 6, y - 27, x + 6, y - 22);
                dc.drawLine(x - 12, y - 16, x + 12, y - 16);
                // One day or one week is marked.
                if (type == WEEK) {
                    dc.drawRoundedRectangle(x - 7, y - 10, 15, 5, 1);
                } else {
                    dc.drawRoundedRectangle(x + 2, y - 10, 6, 5, 1);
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
                dc.drawArc(x, y - 11, 12, Graphics.ARC_CLOCKWISE, 210, 330);
                dc.drawLine(x, y - 11, x + 6, y - 18);
                dc.fillCircle(x, y - 11, 3);
                break;
            case Complications.COMPLICATION_TYPE_RESPIRATION_RATE:
                tint(dc, 0x5CC4FF, ICON);
                dc.drawLine(x, y - 27, x, y - 14);
                line(dc, x, y, LUNG_LEFT);
                line(dc, x, y, LUNG_RIGHT);
                break;
            case Complications.COMPLICATION_TYPE_PULSE_OX:
                tint(dc, 0xFF5A5F, ICON);
                // A drop.
                line(dc, x, y, [-8, -13.5, 0, -27, 8, -13.5] as Array<Numeric>);
                dc.drawArc(x, y - 9, 9, Graphics.ARC_COUNTER_CLOCKWISE, 150, 30);
                break;
            case Complications.COMPLICATION_TYPE_ALTITUDE:
                dc.setColor(shade(ICON_DIM), Graphics.COLOR_TRANSPARENT);
                line(dc, x, y, MOUNTAIN);
                dc.setColor(shade(ICON), Graphics.COLOR_TRANSPARENT);
                line(dc, x, y, SNOW);
                break;
            case Complications.COMPLICATION_TYPE_STEPS:
                tint(dc, _accent, ICON);
                line(dc, x, y, SHOE);
                dc.drawLine(x - 14, y - 1, x + 14, y - 1);
                break;
            case Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE:
                tint(dc, 0x5CC4FF, ICON);
                // Air pressing down on a flat sea-level line.
                dc.drawLine(x - 13, y - 2, x + 13, y - 2);
                dc.drawLine(x, y - 26, x, y - 8);
                line(dc, x, y, [-5, -13, 0, -8, 5, -13] as Array<Numeric>);
                dc.drawLine(x - 10, y - 21, x - 10, y - 10);
                dc.drawLine(x + 10, y - 21, x + 10, y - 10);
                break;
            case Complications.COMPLICATION_TYPE_SOLAR_INPUT:
                tint(dc, AMBER, ICON);
                // A sun over a bolt.
                dc.drawArc(x, y - 13, 8, Graphics.ARC_CLOCKWISE, 180, 0);
                dc.drawLine(x, y - 27, x, y - 25);
                dc.drawLine(x - 10, y - 23, x - 8, y - 21);
                dc.drawLine(x + 10, y - 23, x + 8, y - 21);
                dc.drawLine(x - 13, y - 14, x - 11, y - 14);
                dc.drawLine(x + 13, y - 14, x + 11, y - 14);
                dc.setPenWidth(2);
                line(dc, x, y, [1, -11, -3, -5, 1, -5, -1, 0] as Array<Numeric>);
                break;
            case Complications.COMPLICATION_TYPE_BATTERY:
            case BATTERY_DAYS:
                if (_battery < 20) {
                    dc.setColor(shade(0xFF5A5F), Graphics.COLOR_TRANSPARENT);
                }
                dc.drawRoundedRectangle(x - 15, y - 20, 26, 15, 4);
                dc.drawLine(x + 15, y - 15, x + 15, y - 11);
                // About as wide as the charge, and narrow when it is low.
                var charge = 18 * _battery / 100;
                dc.fillRectangle(x - 11, y - 16, _battery < 20 || charge < 4 ? 4 : charge, 7);
                break;
        }
    }

    // Lines through the points, relative to x and y.
    private function line(dc as Canvas, x as Number, y as Number, points as Array<Numeric>) as Void {
        for (var i = 0; i + 3 < points.size(); i += 2) {
            dc.drawLine(x + points[i], y + points[i + 1], x + points[i + 2], y + points[i + 3]);
        }
    }

    protected function tint(dc as Canvas, color as Number, neutral as Number) as Void {
        var ink = _ink;
        dc.setColor(ink != null ? ink : (_colored && !_dim ? color : shade(neutral)), Graphics.COLOR_TRANSPARENT);
    }

    protected function shade(color as Number) as Number {
        return _dim ? mix(color, 0x000000, 30) : color;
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
                    line(dc, x, y, MOON);
                } else {
                    tint(dc, AMBER, ICON);
                    // With rays, a bare circle would not look like a sun.
                    dc.drawCircle(x, y - 13, 6);
                    for (var i = 0; i < 8; i++) {
                        var sin = Math.sin(i * Math.PI / 4).toFloat();
                        var cos = Math.cos(i * Math.PI / 4).toFloat();
                        dc.drawLine(x + 11 * sin, y - 13 - 11 * cos, x + 13 * sin, y - 13 - 13 * cos);
                    }
                }
                return;
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_THIN_CLOUDS:
                tint(dc, _sunRises ? shade(ICON_DIM) : AMBER, ICON_DIM);
                // Open, where the cloud is in front.
                dc.drawArc(x + 8, y - 20, 6, Graphics.ARC_CLOCKWISE, 163, 315);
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

        // Everything else is a plain cloud. It makes room for what falls from it.
        var base = fall == 0 ? y : y - 3;
        dc.setColor(shade(ICON), Graphics.COLOR_TRANSPARENT);
        dc.drawArc(x - 9, base - 8, 6, Graphics.ARC_CLOCKWISE, 270, 90);
        dc.drawArc(x - 1, base - 11, 8, Graphics.ARC_CLOCKWISE, 164, 24);
        dc.drawArc(x + 6, base - 8, 6, Graphics.ARC_CLOCKWISE, 90, 270);
        dc.drawLine(x - 9, base - 2, x + 6, base - 2);

        if (fall != 0) {
            tint(dc, fall == 1 ? AMBER : (fall == 2 ? 0xEEF1F3 : 0x5CC4FF), ICON);
            if (fall == 1) {
                dc.setPenWidth(2);
                line(dc, x, y, BOLT);
            } else if (fall == 2) {
                dc.fillCircle(x - 7, y + 2, 2);
                dc.fillCircle(x + 7, y + 2, 2);
                dc.fillCircle(x, y + 6, 2);
            } else {
                dc.drawLine(x - 7, y + 1, x - 7, y + 6);
                dc.drawLine(x, y + 1, x, y + 8);
                dc.drawLine(x + 7, y + 1, x + 7, y + 6);
            }
        }
    }
}

// How wide each icon is drawn, 0 without one: the digital time needs none.
function outlineWidth(type as Number) as Number {
    switch (type) {
        case EMPTY:
        case TIME:
            return 0;
        case UV:
            return 35;
        case Complications.COMPLICATION_TYPE_BATTERY:
        case BATTERY_DAYS:
        case Complications.COMPLICATION_TYPE_ALTITUDE:
        case Complications.COMPLICATION_TYPE_WEEKLY_BIKE_DISTANCE:
            return 33;
        case Complications.COMPLICATION_TYPE_CURRENT_WEATHER:
        case Complications.COMPLICATION_TYPE_STEPS:
            return 32;
        case Complications.COMPLICATION_TYPE_SUNRISE:
        case SLEEP_SCORE:
        case WIND:
            return 31;
        case RAIN:
            return 28;
        case Complications.COMPLICATION_TYPE_STRESS:
            return 27;
        case HIGH_LOW:
        case ZONE_TIME:
        case Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT:
            return 26;
        case Complications.COMPLICATION_TYPE_BODY_BATTERY:
        case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES:
            return 25;
        case Complications.COMPLICATION_TYPE_CALORIES:
            return 23;
        case Complications.COMPLICATION_TYPE_PULSE_OX:
            return 21;
    }
    // Heart, recovery, run, floors, calendar, week, VO2 max, respiration, air pressure and solar.
    return 29;
}

// "14/6°", or "--" if one of the two is not known. In degrees Celsius, as Garmin delivers them.
function highLow(high as Numeric?, low as Numeric?, fahrenheit as Boolean) as String {
    if (high == null || low == null) {
        return "--";
    }
    return degrees(high, fahrenheit) + "/" + degrees(low, fahrenheit) + "°";
}

function degrees(celsius as Numeric, fahrenheit as Boolean) as Number {
    return Math.round(fahrenheit ? celsius * 1.8 + 32 : celsius).toNumber();
}

// "14d", hours below a day ("12h"), or "--" if unknown or negative.
function batteryDays(days as Numeric?) as String {
    if (days == null || days < 0) {
        return "--";
    }
    var hours = Math.round(days.toFloat() * 24).toNumber();
    return hours < 24 ? hours + "h" : Math.round(days.toFloat()).toNumber() + "d";
}

// Pascals to hPa ("1013") or inHg ("29.92") for statute units.
function pressureText(pascals as Numeric?, statute as Boolean) as String {
    if (pascals == null || pascals <= 0) {
        return "--";
    }
    if (statute) {
        return (pascals.toFloat() / 3386.389).format("%.2f");
    }
    return Math.round(pascals.toFloat() / 100.0).toNumber().toString();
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

// The next sunrise or sunset, 1 if it is the sunrise, and the part of the day that has passed in percent, 0 at night.
// All times are seconds since local midnight. In a northern summer the sun can set after it: Garmin does not say
// whether such a sunset is a small number or one beyond 24 hours, both work.
function sunEvent(now as Number, sunrise as Number, sunset as Number) as Array<Number> {
    if (sunset <= sunrise) {
        sunset += 86400;
    }
    if (now < sunset - 86400) {
        // Still the day that began yesterday.
        now += 86400;
    }
    var rises = now < sunrise || now >= sunset;
    return [(rises ? sunrise : sunset) % 86400, rises ? 1 : 0,
        rises ? 0 : 100 * (now - sunrise) / (sunset - sunrise)] as Array<Number>;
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
