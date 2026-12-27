import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

// Coordinates are absolute pixels of the fr965 (454 x 454), its only target.
class FaceView extends WatchUi.WatchFace {
    private const C = 227;

    // Shade steps of the tilted surfaces: height, color, height, color, ...
    private const TOP = [
        9, 0x080A0C, 9, 0x0B0E11, 9, 0x0E1216, 15, 0x13181C, 7, 0x171D22,
        8, 0x1A2026, 10, 0x1D252C, 6, 0x232A32, 5, 0x262E37, 6, 0x29323B,
        5, 0x2D3640, 5, 0x2F3942, 5, 0x2A323A, 5, 0x232A30, 2, 0x1D2329
    ] as Array<Number>;
    private const LOW = [
        22, 0x010202, 5, 0x07090B, 5, 0x0A0D0F, 8, 0x0D1215, 5, 0x11161A,
        6, 0x141A1E, 5, 0x171D22, 5, 0x1A2026, 30, 0x1E252B, 13, 0x181E23,
        12, 0x151A1F, 13, 0x12161A, 13, 0x0E1215, 12, 0x0B0E10, 8, 0x090B0D
    ] as Array<Number>;
    private const PLATE = [
        2, 0xAEB8C1, 14, 0x14191D, 14, 0x0E1215, 106, 0x080B0E,
        2, 0x7A8792, 6, 0x2A323A
    ] as Array<Number>;

    // Field icons, relative to the icon's center and the text baseline.
    private const HEART = [[-14, -14], [14, -14], [0, 0]] as Array<Point2D>;
    private const FLAME = [
        [1, -28], [4, -20], [11, -10], [8, -3], [0, 1], [-8, -3],
        [-11, -10], [-10, -16], [-6, -20], [-3, -16], [-2, -22]
    ] as Array<Point2D>;
    private const BOLT = [[3, -7], [-5, 2], [0, 2], [-3, 9], [6, -1], [1, -1]] as Array<Point2D>;
    private const ARROW_UP = [[-5, -20], [0, -26], [5, -20]] as Array<Point2D>;
    private const ARROW_DOWN = [[-5, -26], [5, -26], [0, -20]] as Array<Point2D>;

    private const SHOE = [
        [163, 381], [168, 383], [172, 378], [174, 378], [184, 387], [198, 392], [201, 396], [163, 396]
    ] as Array<Point2D>;

    // Garmin's scalable system fonts, nothing is bundled.
    private var _timeFont as FontType;
    private var _dateFont as FontType;
    private var _dataFont as FontType;
    private var _labelFont as FontType;
    private var _aodTimeFont as FontType;
    private var _aodDateFont as FontType;

    // The accent and its darker shades, set in onShow().
    private var _accent as Number = 0;
    private var _accentEdge as Number = 0;
    private var _accentShadow as Number = 0;
    private var _accentDim as Number = 0;

    private var _asleep as Boolean = false;

    // Read once per wake-up in load().
    private var _battery as Number = 0;
    private var _steps as Number = 0;
    private var _stepArc as Number = 0;
    private var _condition as Number = Weather.CONDITION_UNKNOWN;
    private var _sun as String = "--";
    private var _sunRises as Boolean = false;
    private var _values as Array<String> = ["", "", "", ""] as Array<String>;

    // Complication types and short names of the four fields, set in onShow().
    private var _fields as Array<Number> = [0, 0, 0, 0] as Array<Number>;
    private var _labels as Array<String> = ["", "", "", ""] as Array<String>;

    function initialize() {
        WatchFace.initialize();
        _timeFont = font("RobotoCondensedBold", 157);
        _dateFont = font("RobotoCondensedBold", 57);
        _dataFont = font("RobotoCondensedBold", 36);
        _labelFont = font("RobotoCondensedBold", 20);
        _aodTimeFont = font("RobotoCondensedRegular", 140);
        _aodDateFont = font("RobotoCondensedRegular", 50);
    }

    function onShow() as Void {
        for (var i = 0; i < 4; i++) {
            _fields[i] = setting(i);
            var complication = complicationOf(_fields[i]);
            var label = complication == null ? null : complication.shortLabel;
            _labels[i] = label == null ? "" : label.toString();
        }
        _accent = ACCENTS[setting(ACCENT)];
        _accentEdge = mix(_accent, 0x000000, 55);
        _accentShadow = mix(_accent, 0x000000, 82);
        _accentDim = mix(_accent, 0x6A7075, 45);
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
        _battery = System.getSystemStats().battery.toNumber();

        var activity = ActivityMonitor.getInfo();
        var steps = activity.steps;
        var goal = activity.stepGoal;
        _steps = steps == null ? 0 : steps;
        _stepArc = goal == null || goal == 0 ? 0 : 152 * _steps / goal;
        if (_stepArc > 152) {
            _stepArc = 152;
        }

        var clock = System.getClockTime();
        var now = clock.hour * 3600 + clock.min * 60;
        var sunrise = read(Complications.COMPLICATION_TYPE_SUNRISE) as Number?;
        var sunset = read(Complications.COMPLICATION_TYPE_SUNSET) as Number?;
        _sun = "--";
        if (sunrise != null && sunset != null) {
            // Both are seconds since local midnight; the next one counts.
            _sunRises = now < sunrise || now >= sunset;
            var next = _sunRises ? sunrise : sunset;
            _sun = (next / 3600).format("%02d") + ":" + (next / 60 % 60).format("%02d");
        }

        for (var i = 0; i < 4; i++) {
            _values[i] = fieldValue(_fields[i]);
        }
    }

    private function fieldValue(type as Number) as String {
        if (type == Complications.COMPLICATION_TYPE_SUNRISE) {
            return _sun;
        }
        var value = read(type);
        if (type == Complications.COMPLICATION_TYPE_CURRENT_WEATHER) {
            _condition = value == null ? Weather.CONDITION_UNKNOWN : value as Number;
            value = read(Complications.COMPLICATION_TYPE_CURRENT_TEMPERATURE);
            return value == null ? "--" : value + "°";
        }
        return value == null ? "--" : value.toString();
    }

    private function read(type as Number) as Number or String or Null {
        var complication = complicationOf(type);
        var value = complication == null ? null : complication.value;
        if (value == null || value instanceof String) {
            return value;
        }
        return value.toNumber();
    }

    function onUpdate(dc as Dc) as Void {
        var today = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var date = Lang.format("$1$ $2$. $3$", [today.day_of_week, today.day, today.month]).toUpper();
        var hour = today.hour.format("%02d");
        var minute = today.min.format("%02d");

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);

        if (_asleep) {
            // Burn-in protection: a loop of 16 places within 4 px of the center, one step a minute.
            var x = (today.min % 16 - 8).abs() - 4;
            var y = ((today.min + 4) % 16 - 8).abs() - 4;
            dc.setColor(0xB4B4B4, Graphics.COLOR_TRANSPARENT);
            text(dc, C + x, 118 + y, _aodDateFont, date, Graphics.TEXT_JUSTIFY_CENTER);
            text(dc, C + x, 250 + y, _aodTimeFont, ":", Graphics.TEXT_JUSTIFY_CENTER);
            text(dc, 209 + x, 250 + y, _aodTimeFont, hour, Graphics.TEXT_JUSTIFY_RIGHT);
            dc.setColor(_accentDim, Graphics.COLOR_TRANSPARENT);
            text(dc, 245 + x, 250 + y, _aodTimeFont, minute, Graphics.TEXT_JUSTIFY_LEFT);
            return;
        }

        drawSurface(dc, 22, TOP);
        drawSurface(dc, 272, LOW);

        // Black channel around the surfaces, the two arcs run in it.
        dc.setPenWidth(24);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(C, C, 217);
        dc.setPenWidth(2);
        dc.setColor(0x39434C, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(C, C, 205);

        dc.setPenWidth(9);
        var batteryColor = _battery < 20 ? 0xFF5A5F : 0xA8E34B;
        drawArc(dc, 152, 124 * _battery / 100, 124, Graphics.ARC_CLOCKWISE, batteryColor);
        drawArc(dc, 194, _stepArc, 152, Graphics.ARC_COUNTER_CLOCKWISE, _accent);

        drawSurface(dc, 128, PLATE);

        // Twice below in darker shades: the edge of the raised digits.
        drawTime(dc, 5, hour, 0x262C32, minute, _accentShadow);
        drawTime(dc, 3, hour, 0x5A646D, minute, _accentEdge);
        drawTime(dc, 0, hour, 0xEEF1F3, minute, _accent);

        dc.setColor(batteryColor, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(170, 39, 28, 16, 4);
        dc.fillRectangle(200, 44, 3, 6);

        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(SHOE);
        dc.fillRectangle(163, 398, 38, 5);

        dc.setColor(0xEEF1F3, Graphics.COLOR_TRANSPARENT);
        text(dc, C, 118, _dateFont, date, Graphics.TEXT_JUSTIFY_CENTER);
        text(dc, 209, 406, _dataFont, _steps.toString(), Graphics.TEXT_JUSTIFY_LEFT);

        dc.setColor(0xC4C9CF, Graphics.COLOR_TRANSPARENT);
        text(dc, C, 253, _timeFont, ":", Graphics.TEXT_JUSTIFY_CENTER);
        text(dc, 211, 60, _dataFont, _battery + " %", Graphics.TEXT_JUSTIFY_LEFT);

        for (var i = 0; i < 4; i++) {
            drawField(dc, i % 2 == 0 ? 110 : 256, i < 2 ? 306 : 349, _fields[i], _labels[i],
                _values[i]);
        }
    }

    // y is the baseline.
    private function text(dc as Dc, x as Number, y as Number, font as FontType, value as String,
            justify as TextJustification) as Void {
        dc.drawText(x, y - Graphics.getFontAscent(font), font, value, justify);
    }

    private function drawTime(dc as Dc, drop as Number, hour as String, hourColor as Number,
            minute as String, minuteColor as Number) as Void {
        dc.setColor(hourColor, Graphics.COLOR_TRANSPARENT);
        text(dc, 206, 253 + drop, _timeFont, hour, Graphics.TEXT_JUSTIFY_RIGHT);
        dc.setColor(minuteColor, Graphics.COLOR_TRANSPARENT);
        text(dc, 248, 253 + drop, _timeFont, minute, Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function drawSurface(dc as Dc, y as Number, steps as Array<Number>) as Void {
        for (var i = 0; i < steps.size(); i += 2) {
            dc.setColor(steps[i + 1], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, y, 454, steps[i]);
            y += steps[i];
        }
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

    // x is the icon's center, y the text baseline.
    private function drawField(dc as Dc, x as Number, y as Number, type as Number, label as String,
            value as String) as Void {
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
                // The only value that is read on every redraw.
                var activity = Activity.getActivityInfo();
                var pulse = activity == null ? null : activity.currentHeartRate;
                value = pulse == null ? "--" : pulse.toString();
                break;
            case Complications.COMPLICATION_TYPE_CALORIES:
                dc.setColor(0xFF8A3D, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, FLAME);
                break;
            default:
                // No icon of its own: Garmin's short label (up to five characters).
                dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
                text(dc, x + 21, y - 6, _labelFont, label, Graphics.TEXT_JUSTIFY_RIGHT);
        }
        dc.setColor(0xC4C9CF, Graphics.COLOR_TRANSPARENT);
        text(dc, x + 27, y, _dataFont, value, Graphics.TEXT_JUSTIFY_LEFT);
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
