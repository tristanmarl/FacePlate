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

// Coordinates are absolute pixels of the fr965 (454 x 454), its only target.
class FaceView extends WatchUi.WatchFace {
    private const C = 227;

    // Fixed English, FORMAT_MEDIUM would follow the watch language.
    private const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;
    private const MONTHS = [
        "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"
    ] as Array<String>;

    // Field icons, relative to the icon's center and the text baseline.
    private const HEART = [[-14, -14], [14, -14], [0, 0]] as Array<Point2D>;
    private const FLAME = [
        [1, -28], [4, -20], [11, -10], [8, -3], [0, 1], [-8, -3],
        [-11, -10], [-10, -16], [-6, -20], [-3, -16], [-2, -22]
    ] as Array<Point2D>;
    private const BOLT = [[3, -7], [-5, 2], [0, 2], [-3, 9], [6, -1], [1, -1]] as Array<Point2D>;
    private const ARROW_UP = [[-5, -20], [0, -26], [5, -20]] as Array<Point2D>;
    private const ARROW_DOWN = [[-5, -26], [5, -26], [0, -20]] as Array<Point2D>;

    private const STAIRS = [
        [-14, 0], [-14, -7], [-7, -7], [-7, -13], [0, -13], [0, -19], [7, -19], [7, -25], [14, -25], [14, 0]
    ] as Array<Point2D>;
    private const BELL = [
        [-3, -26], [3, -26], [8, -21], [9, -10], [13, -5], [-13, -5], [-9, -10], [-8, -21]
    ] as Array<Point2D>;
    private const LUNG_LEFT = [
        [-3, -16], [-6, -21], [-9, -19], [-13, -9], [-13, 0], [-3, -4]
    ] as Array<Point2D>;
    private const LUNG_RIGHT = [
        [3, -16], [6, -21], [9, -19], [13, -9], [13, 0], [3, -4]
    ] as Array<Point2D>;
    private const DROP = [[0, -27], [8, -13], [-8, -13]] as Array<Point2D>;
    private const MOUNTAIN = [
        [-15, 0], [-4, -24], [3, -11], [6, -16], [15, 0]
    ] as Array<Point2D>;
    private const SNOW = [[-4, -24], [0, -16], [-4, -13], [-8, -16]] as Array<Point2D>;

    private const SHOE = [
        [-16, -19], [-12, -17], [-8, -21], [-6, -21], [2, -14], [13, -10], [16, -6], [-16, -6]
    ] as Array<Point2D>;

    // Steps around a circle of 3 px.
    private const OUTLINE = [
        [3, 0], [2, 2], [0, 3], [-2, 2], [-3, 0], [-2, -2], [0, -3], [2, -2]
    ] as Array<Array<Number> >;

    // Garmin's scalable system fonts, nothing is bundled.
    private var _timeFont as FontType;
    private var _dateFont as FontType;
    private var _dataFont as FontType;
    private var _aodTimeFont as FontType;
    private var _aodDateFont as FontType;

    // The accent and its darker shades, set in onShow().
    private var _accent as Number = 0;
    private var _accentEdge as Number = 0;
    private var _accentShadow as Number = 0;
    private var _accentDim as Number = 0;

    private var _asleep as Boolean = false;
    // The time in always-on as outlines only.
    private var _outlined as Boolean = false;

    // Read once per wake-up in load().
    private var _is24Hour as Boolean = true;
    private var _battery as Number = 0;
    private var _steps as Number = 0;
    private var _condition as Number = Weather.CONDITION_UNKNOWN;
    private var _sun as String = "--";
    private var _sunRises as Boolean = false;
    private var _values as Array<String> = ["", "", "", ""] as Array<String>;

    // Percent of the top and the bottom arc.
    private var _arcs as Array<Number> = [0, 0] as Array<Number>;
    private var _arcValues as Array<String> = ["", ""] as Array<String>;
    private var _daylight as Number = 0;

    // Complication types of the two arcs and the four fields, set in onShow().
    private var _arcTypes as Array<Number> = [0, 0] as Array<Number>;
    private var _fields as Array<Number> = [0, 0, 0, 0] as Array<Number>;

    function initialize() {
        WatchFace.initialize();
        _timeFont = font("RobotoCondensedBold", 172);
        _dateFont = font("RobotoCondensedBold", 72);
        _dataFont = font("RobotoCondensedBold", 44);
        _aodTimeFont = font("RobotoCondensedRegular", 148);
        _aodDateFont = font("RobotoCondensedRegular", 59);
    }

    function onShow() as Void {
        for (var i = 0; i < 4; i++) {
            _fields[i] = setting(i);
        }
        _arcTypes = [setting(TOP_ARC), setting(BOTTOM_ARC)] as Array<Number>;
        _accent = ACCENTS[setting(ACCENT)];
        _accentEdge = mix(_accent, 0x000000, 55);
        _accentShadow = mix(_accent, 0x000000, 82);
        _accentDim = mix(_accent, 0x000000, 30);
        _outlined = setting(ALWAYS_ON) == 1;
        load();
    }

    function onExitSleep() as Void {
        _asleep = false;
        load();
    }

    function onEnterSleep() as Void {
        _asleep = true;
        WatchUi.requestUpdate();
    }

    private function load() as Void {
        _is24Hour = System.getDeviceSettings().is24Hour;
        _battery = System.getSystemStats().battery.toNumber();

        var steps = ActivityMonitor.getInfo().steps;
        _steps = steps == null ? 0 : steps;

        var clock = System.getClockTime();
        var now = clock.hour * 3600 + clock.min * 60;
        var sunrise = read(Complications.COMPLICATION_TYPE_SUNRISE) as Number?;
        var sunset = read(Complications.COMPLICATION_TYPE_SUNSET) as Number?;
        _sun = "--";
        _daylight = 0;
        if (sunrise != null && sunset != null) {
            // Both are seconds since local midnight; the next one counts.
            _sunRises = now < sunrise || now >= sunset;
            // Empty at night.
            if (sunset > sunrise && now < sunset) {
                _daylight = 100 * (now - sunrise) / (sunset - sunrise);
            }
            var next = _sunRises ? sunrise : sunset;
            _sun = hourText(next / 3600) + ":" + (next / 60 % 60).format("%02d");
        }

        for (var i = 0; i < 4; i++) {
            _values[i] = fieldValue(_fields[i]);
        }
        for (var i = 0; i < 2; i++) {
            var part = arcValue(_arcTypes[i]);
            _arcs[i] = part < 0 ? 0 : (part > 100 ? 100 : part);
            _arcValues[i] = fieldValue(_arcTypes[i]);
        }
    }

    // In percent, not limited yet.
    private function arcValue(type as Number) as Number {
        var activity = ActivityMonitor.getInfo();
        switch (type) {
            case Complications.COMPLICATION_TYPE_BATTERY:
                return _battery;
            case Complications.COMPLICATION_TYPE_SUNRISE:
                return _daylight;
            case Complications.COMPLICATION_TYPE_STEPS:
                return percent(_steps, activity.stepGoal);
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED:
                return percent(activity.floorsClimbed, activity.floorsClimbedGoal);
            case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES:
                var minutes = activity.activeMinutesWeek;
                return percent(minutes == null ? null : minutes.total, activity.activeMinutesWeekGoal);
        }
        // Body Battery and stress run from 0 to 100.
        var value = read(type);
        return value instanceof Number ? value : 0;
    }

    private function percent(value as Number?, goal as Number?) as Number {
        return value == null || goal == null || goal == 0 ? 0 : 100 * value / goal;
    }

    private function fieldValue(type as Number) as String {
        if (type == Complications.COMPLICATION_TYPE_STEPS) {
            return _steps.toString();
        }
        if (type == Complications.COMPLICATION_TYPE_BATTERY) {
            return _battery + "%";
        }
        if (type == Complications.COMPLICATION_TYPE_SUNRISE) {
            return _sun;
        }
        // Garmin delivers metric values only.
        var settings = System.getDeviceSettings();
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
        return value instanceof String ? value : Math.round(value).toNumber() + unit;
    }

    private function hourText(hour as Number) as String {
        return _is24Hour ? hour.format("%02d") : ((hour + 11) % 12 + 1).toString();
    }

    private function read(type as Number) as Complications.Value? {
        var complication = complicationOf(type);
        return complication == null ? null : complication.value;
    }

    function onUpdate(dc as Dc) as Void {
        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var date = DAYS[today.day_of_week as Number - 1] + " " + today.day + " "
            + MONTHS[today.month as Number - 1];
        var hour = hourText(today.hour);
        var minute = today.min.format("%02d");

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);

        if (_asleep) {
            // Burn-in protection: a loop of 16 places within 4 px of the center, one step a minute.
            var x = (today.min % 16 - 8).abs() - 4;
            var y = ((today.min + 4) % 16 - 8).abs() - 4;
            dc.setColor(0x9C9C9C, Graphics.COLOR_TRANSPARENT);
            text(dc, C + x, 138 + y, _aodDateFont, date, Graphics.TEXT_JUSTIFY_CENTER);
            var middle = C + x + timeShift(dc, _aodTimeFont, hour, minute);
            drawDimTime(dc, middle, 272 + y, ":", Graphics.TEXT_JUSTIFY_CENTER, 0x9C9C9C);
            drawDimTime(dc, middle - 18, 272 + y, hour, Graphics.TEXT_JUSTIFY_RIGHT, 0x9C9C9C);
            drawDimTime(dc, middle + 18, 272 + y, minute, Graphics.TEXT_JUSTIFY_LEFT, _accentDim);
            return;
        }

        dc.setPenWidth(2);
        dc.setColor(0x39434C, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(C, C, 205);

        dc.setPenWidth(9);
        drawArc(dc, 152, 124 * _arcs[0] / 100, 124, Graphics.ARC_CLOCKWISE, arcColor(_arcTypes[0]));
        drawArc(dc, 194, 152 * _arcs[1] / 100, 152, Graphics.ARC_COUNTER_CLOCKWISE, arcColor(_arcTypes[1]));

        // The raised plate: black, it only shows by its edges and cuts off the arcs.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, 160, 454, 134);
        dc.setColor(0xAEB8C1, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, 158, 454, 2);
        dc.setColor(0x7A8792, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, 294, 454, 2);
        dc.setColor(0x2A323A, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, 296, 454, 6);

        var middle = C + timeShift(dc, _timeFont, hour, minute);
        // Twice below in darker shades: the edge of the raised digits.
        drawTime(dc, middle, 5, hour, 0x262C32, minute, _accentShadow);
        drawTime(dc, middle, 3, hour, 0x5A646D, minute, _accentEdge);
        drawTime(dc, middle, 0, hour, 0xEEF1F3, minute, _accent);

        // A low battery takes the place of the top arc's label, unless the bottom arc shows it already.
        var battery = Complications.COMPLICATION_TYPE_BATTERY as Number;
        if (_battery < 20 && _arcTypes[1] != battery) {
            drawArcLabel(dc, 70, battery, _battery + "%");
        } else {
            drawArcLabel(dc, 70, _arcTypes[0], _arcValues[0]);
        }
        drawArcLabel(dc, 420, _arcTypes[1], _arcValues[1]);

        dc.setColor(0xEEF1F3, Graphics.COLOR_TRANSPARENT);
        text(dc, C, 138, _dateFont, date, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0xC4C9CF, Graphics.COLOR_TRANSPARENT);
        text(dc, middle, 279, _timeFont, ":", Graphics.TEXT_JUSTIFY_CENTER);
        text(dc, middle + 29 + dc.getTextWidthInPixels(minute, _timeFont), 279, _dataFont,
            today.sec.format("%02d"), Graphics.TEXT_JUSTIFY_LEFT);

        for (var i = 0; i < 4; i++) {
            drawField(dc, i % 2 == 0 ? 106 : 246, i < 2 ? 337 : 378, _fields[i], _values[i]);
        }
    }

    // Part of the time in always-on. The SDK has no outlined text: the outline is the text drawn
    // around its place, with the text itself in black on top.
    private function drawDimTime(dc as Dc, x as Number, y as Number, value as String,
            justify as TextJustification, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (_outlined) {
            for (var i = 0; i < OUTLINE.size(); i++) {
                text(dc, x + OUTLINE[i][0], y + OUTLINE[i][1], _aodTimeFont, value, justify);
            }
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        }
        text(dc, x, y, _aodTimeFont, value, justify);
    }

    // y is the baseline.
    private function text(dc as Dc, x as Number, y as Number, font as FontType, value as String,
            justify as TextJustification) as Void {
        dc.drawText(x, y - Graphics.getFontAscent(font), font, value, justify);
    }

    // From the center to the colon, so that the whole time is centered. Zero for two-digit hours.
    private function timeShift(dc as Dc, font as FontType, hour as String, minute as String) as Number {
        return (dc.getTextWidthInPixels(hour, font) - dc.getTextWidthInPixels(minute, font)) / 2;
    }

    private function drawTime(dc as Dc, x as Number, drop as Number, hour as String, hourColor as Number,
            minute as String, minuteColor as Number) as Void {
        dc.setColor(hourColor, Graphics.COLOR_TRANSPARENT);
        text(dc, x - 21, 279 + drop, _timeFont, hour, Graphics.TEXT_JUSTIFY_RIGHT);
        dc.setColor(minuteColor, Graphics.COLOR_TRANSPARENT);
        text(dc, x + 21, 279 + drop, _timeFont, minute, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Equal angles would draw a full circle, so empty parts are skipped.
    private function drawArc(dc as Dc, start as Number, filled as Number, length as Number,
            direction as ArcDirection, color as Number) as Void {
        var sign = direction == Graphics.ARC_CLOCKWISE ? -1 : 1;
        var split = start + sign * filled;
        if (filled < length) {
            dc.setColor(0x303236, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(C, C, 217, direction, split, start + sign * length);
        }
        if (filled > 0) {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(C, C, 217, direction, start, split);
        }
    }

    private function drawField(dc as Dc, x as Number, y as Number, type as Number,
            value as String) as Void {
        drawIcon(dc, x, y, type);
        if (type == Complications.COMPLICATION_TYPE_HEART_RATE) {
            // The only value that is read on every redraw.
            var activity = Activity.getActivityInfo();
            var pulse = (activity == null ? null : activity.currentHeartRate) as Number?;
            value = pulse == null ? "--" : pulse.toString();
        }
        dc.setColor(0xC4C9CF, Graphics.COLOR_TRANSPARENT);
        text(dc, x + 25, y, _dataFont, value, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // The icon says what an arc shows, the value is exact. Icon (32 px), gap (8 px) and value are
    // centered as one.
    private function drawArcLabel(dc as Dc, y as Number, type as Number, value as String) as Void {
        var left = C - (40 + dc.getTextWidthInPixels(value, _dataFont)) / 2;
        drawIcon(dc, left + 16, y, type);
        dc.setColor(type == Complications.COMPLICATION_TYPE_BATTERY && _battery < 20 ? 0xFF5A5F : 0xEEF1F3,
            Graphics.COLOR_TRANSPARENT);
        text(dc, left + 40, y, _dataFont, value, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // The arcs have the colors of their icons.
    private function arcColor(type as Number) as Number {
        switch (type) {
            case Complications.COMPLICATION_TYPE_BATTERY:
                return _battery < 20 ? 0xFF5A5F : 0xA8E34B;
            case Complications.COMPLICATION_TYPE_BODY_BATTERY:
                return 0x5CC4FF;
            case Complications.COMPLICATION_TYPE_STEPS:
                return _accent;
            case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES:
                return 0xA8E34B;
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED:
                return 0xB79BFF;
        }
        // Stress and daylight.
        return 0xFFB020;
    }

    // x is the icon's center, y the text baseline.
    private function drawIcon(dc as Dc, x as Number, y as Number, type as Number) as Void {
        switch (type) {
            case Complications.COMPLICATION_TYPE_CURRENT_WEATHER:
                drawWeather(dc, x, y);
                break;
            case Complications.COMPLICATION_TYPE_SUNRISE:
                dc.setColor(0xFFB020, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, _sunRises ? ARROW_UP : ARROW_DOWN);
                dc.fillRectangle(x - 15, y - 3, 30, 3);
                dc.setClip(x - 15, y - 18, 30, 13);
                dc.fillCircle(x, y - 5, 10);
                dc.clearClip();
                break;
            case Complications.COMPLICATION_TYPE_HEART_RATE:
                dc.setColor(0xFF5A5F, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x - 7, y - 18, 8);
                dc.fillCircle(x + 7, y - 18, 8);
                polygon(dc, x, y, HEART);
                break;
            case Complications.COMPLICATION_TYPE_CALORIES:
                dc.setColor(0xFF8A3D, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, FLAME);
                break;
            case Complications.COMPLICATION_TYPE_BODY_BATTERY:
                dc.setColor(0x5CC4FF, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x, y - 22, 5);
                dc.fillRoundedRectangle(x - 10, y - 16, 20, 18, 6);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y - 8, BOLT);
                break;
            case Complications.COMPLICATION_TYPE_STRESS:
                // A tense face.
                dc.setColor(0xFFB020, Graphics.COLOR_TRANSPARENT);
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
                dc.setColor(0xA8E34B, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x - 4, y - 27, 8, 3);
                dc.setPenWidth(3);
                dc.drawCircle(x, y - 11, 11);
                dc.drawLine(x, y - 11, x, y - 18);
                dc.drawLine(x, y - 11, x + 5, y - 11);
                break;
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED:
                dc.setColor(0xB79BFF, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, STAIRS);
                break;
            case Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT:
                dc.setColor(0xFFB020, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, BELL);
                dc.fillCircle(x, y - 2, 3);
                break;
            case Complications.COMPLICATION_TYPE_CALENDAR_EVENTS:
                dc.setColor(0x5CC4FF, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x - 8, y - 27, 3, 5);
                dc.fillRectangle(x + 5, y - 27, 3, 5);
                dc.fillRoundedRectangle(x - 13, y - 24, 26, 25, 4);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x - 10, y - 17, 20, 2);
                dc.fillRectangle(x + 2, y - 10, 6, 6);
                break;
            case Complications.COMPLICATION_TYPE_VO2MAX_RUN:
                // A gauge.
                dc.setColor(0xA8E34B, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(5);
                dc.drawArc(x, y - 9, 12, Graphics.ARC_CLOCKWISE, 210, 330);
                dc.setPenWidth(3);
                dc.drawLine(x, y - 9, x + 5, y - 16);
                dc.fillCircle(x, y - 9, 3);
                break;
            case Complications.COMPLICATION_TYPE_RESPIRATION_RATE:
                dc.setColor(0x5CC4FF, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x - 1, y - 27, 3, 13);
                polygon(dc, x, y, LUNG_LEFT);
                polygon(dc, x, y, LUNG_RIGHT);
                break;
            case Complications.COMPLICATION_TYPE_PULSE_OX:
                dc.setColor(0xFF5A5F, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x, y - 9, 9);
                polygon(dc, x, y, DROP);
                break;
            case Complications.COMPLICATION_TYPE_ALTITUDE:
                dc.setColor(0x8A96A1, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, MOUNTAIN);
                dc.setColor(0xEEF1F3, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, SNOW);
                break;
            case Complications.COMPLICATION_TYPE_STEPS:
                dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, SHOE);
                dc.fillRectangle(x - 16, y - 4, 32, 4);
                break;
            case Complications.COMPLICATION_TYPE_BATTERY:
                dc.setColor(arcColor(type), Graphics.COLOR_TRANSPARENT);
                dc.fillRoundedRectangle(x - 16, y - 21, 28, 16, 4);
                dc.fillRectangle(x + 14, y - 16, 3, 6);
                break;
        }
    }

    private function polygon(dc as Dc, x as Number, y as Number, points as Array<Point2D>) as Void {
        var transform = new Graphics.AffineTransform();
        transform.translate(x.toFloat(), y.toFloat());
        dc.fillPolygon(transform.transformPoints(points));
    }

    private function drawWeather(dc as Dc, x as Number, y as Number) as Void {
        // At night the next event is the sunrise: a pale disc instead of the sun.
        var sky = _sunRises ? 0xC4C9CF : 0xFFB020;
        var fall = 0;
        switch (_condition) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_FAIR:
                dc.setColor(sky, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x, y - 12, 11);
                return;
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_THIN_CLOUDS:
                dc.setColor(sky, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x + 8, y - 20, 8);
                break;
            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_CHANCE_OF_THUNDERSTORMS:
                fall = 0xFFB020;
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
                fall = 0xFFFFFF;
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
                fall = 0x5CC4FF;
                break;
        }

        // Everything else is a plain cloud.
        dc.setColor(0xC4C9CF, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - 9, y - 10, 6);
        dc.fillCircle(x, y - 15, 9);
        dc.fillCircle(x + 10, y - 10, 6);
        dc.fillRectangle(x - 9, y - 12, 19, 8);

        if (fall != 0) {
            dc.setColor(fall, Graphics.COLOR_TRANSPARENT);
            if (fall == 0xFFB020) {
                polygon(dc, x, y, BOLT);
            } else if (fall == 0xFFFFFF) {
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

function font(face as String, size as Number) as VectorFont {
    return Graphics.getVectorFont({:face => face, :size => size}) as VectorFont;
}
