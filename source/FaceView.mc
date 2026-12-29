import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;
import Toybox.Weather;

// Coordinates are pixels of a 454 x 454 display, Canvas.mc scales them for the other sizes.
class FaceView extends WatchUi.WatchFace {
    private const C = 227;
    private const WHITE = 0xEEF1F3;
    // The hands. Not 0xFFFFFF, with full alpha that would be COLOR_TRANSPARENT.
    private const LIGHT = 0xFEFEFE;
    // Gray icons, and the parts of them that stand back.
    private const ICON = 0xB8C0C7;
    private const ICON_DIM = 0x7D868E;
    // Hands and date in always-on.
    private const DIM = 0x9C9C9C;

    // Fixed English, FORMAT_MEDIUM would follow the watch language.
    private const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;

    // The triangle is at 12, the date at 3, a field at 9.
    private const NUMERALS = [
        [1, 313, 78], [2, 376, 141], [4, 376, 313], [5, 313, 376], [6, 227, 399],
        [7, 141, 376], [8, 78, 313], [10, 78, 141], [11, 141, 78]
    ] as Array<Array<Number> >;

    private const HOUR_MARK = [[-4, -223], [4, -223], [4, -205], [-4, -205]] as Array<Array<Number> >;

    // The hands, pointing to 12, relative to the center: outline, then the white root, which ends before the data.
    private const HOUR = [[-6, 0], [-13, -87], [0, -118], [13, -87], [6, 0]] as Array<Array<Number> >;
    private const HOUR_ROOT = [[-6, 0], [-10, -45], [10, -45], [6, 0]] as Array<Array<Number> >;
    private const MINUTE = [[-5, 0], [-10, -152], [0, -205], [10, -152], [5, 0]] as Array<Array<Number> >;
    private const MINUTE_ROOT = [[-5, 0], [-7, -72], [7, -72], [5, 0]] as Array<Array<Number> >;

    // Where the fields (top, left, bottom) and the date may move to: left, top, width, height.
    private const BANDS = [
        [106, 105, 253, 40], [30, 177, 200, 100], [95, 309, 264, 40], [302, 172, 124, 110]
    ] as Array<Array<Number> >;

    private const SECOND = [[0, 40], [0, -212]] as Array<Array<Number> >;

    // In the order of FIELDS.
    private const ICON_WIDTHS = [
        32, 28, 30, 30, 32, 22, 20, 26, 30, 22, 28, 28, 33, 26, 26, 30, 28, 26, 18, 0
    ] as Array<Number>;

    // Field icons, relative to the icon's center and the text baseline.
    private const HEART = [[-14, -14], [14, -14], [0, 0]] as Array<Point2D>;
    private const FLAME = [
        [1, -28], [4, -20], [11, -10], [8, -3], [0, 1], [-8, -3],
        [-11, -10], [-10, -16], [-6, -20], [-3, -16], [-2, -22]
    ] as Array<Point2D>;
    private const MOON = [
        [3, -23], [-3, -23], [-7, -20], [-10, -16], [-11, -10], [-9, -5], [-5, -2], [1, -1], [6, -3],
        [10, -6], [11, -8], [6, -6], [1, -8], [-2, -11], [-4, -16], [-3, -20]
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

    // Lines from and to, the head is a circle.
    private const RUNNER = [
        [2, -18, -2, -9], [-2, -9, 5, -5], [5, -5, 3, 1], [-2, -9, -6, -3], [-6, -3, -13, -4],
        [2, -18, -7, -16], [-7, -16, -10, -11], [2, -17, 7, -12], [7, -12, 12, -14]
    ] as Array<Array<Number> >;
    private const ARROW_BACK = [[-15, -14], [-4, -14], [-10, -6]] as Array<Point2D>;

    private const SHOE = [
        [-16, -19], [-12, -17], [-8, -21], [-6, -21], [2, -14], [13, -10], [16, -6], [-16, -6]
    ] as Array<Point2D>;

    // Garmin's scalable system fonts, nothing is bundled.
    private var _numeralFont as FontType;
    private var _dataFont as FontType;
    private var _aodDateFont as FontType;

    // Ends of the 60 minute marks.
    private var _marks as Array<Array<Float> > = [] as Array<Array<Float> >;

    // Everything but the hands, only what changes is redrawn. Null if there is no graphics memory, then
    // everything is drawn every time.
    private var _face as BufferedBitmap? = null;
    // What it shows: the fixed parts, the lit marks of the ring (-99 is none drawn yet), fields and date.
    private var _shown as String = "";
    private var _shownLit as Number = -99;
    private var _shownSpots as Array<String> = ["", "", "", ""] as Array<String>;
    // The minute for which the fields and the date were moved out of the way of the hands.
    private var _placedMinute as Number = -1;
    // Fields that have room beside the hands only without their icon.
    private var _bare as Array<Boolean> = [false, false, false] as Array<Boolean>;

    // 0 sweeping, 1 ticking, 2 off.
    private var _secondHand as Number = 0;
    // Setting HANDS: the data makes way only for 0, 1 is see-through.
    private var _hands as Number = 0;
    // Moves the sweeping second hand while awake.
    private var _timer as Timer.Timer = new Timer.Timer();
    // Added to System.getTimer() this is the time within the minute in milliseconds.
    private var _secondOffset as Number = 0;

    private var _accent as Number = 0;
    private var _colored as Boolean = false;
    private var _asleep as Boolean = false;

    // Read once per wake-up in load().
    private var _is24Hour as Boolean = true;
    private var _battery as Number = 0;
    private var _steps as Number = 0;
    // Complication type and percent of the minute ring.
    private var _ring as Number = 0;
    private var _ringPart as Number = 0;
    private var _condition as Number = Weather.CONDITION_UNKNOWN;
    private var _sun as String = "--";
    private var _sunAngle as Decimal? = null;
    private var _sunRises as Boolean = false;
    private var _values as Array<String> = ["", "", ""] as Array<String>;

    // Complication types of the three fields.
    private var _fields as Array<Number> = [0, 0, 0] as Array<Number>;

    function initialize() {
        WatchFace.initialize();
        _numeralFont = font("RobotoCondensedBold", 59);
        _dataFont = font("RobotoCondensedBold", 43);
        _aodDateFont = font("RobotoCondensedRegular", 43);
        for (var i = 0; i < 60; i++) {
            var x = Math.sin(i * Math.PI / 30).toFloat();
            var y = -Math.cos(i * Math.PI / 30).toFloat();
            var inner = i % 5 == 0 ? 207 : 213;
            _marks.add([C + inner * x, C + inner * y, C + 223 * x, C + 223 * y] as Array<Float>);
        }
        try {
            _face = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)}).get()
                as BufferedBitmap;
        } catch (e instanceof Lang.Exception) {
            _face = null;
        }
    }

    function onShow() as Void {
        _ring = setting(RING);
        _accent = setting(ACCENT);
        _colored = setting(ICONS) == 1;
        _secondHand = setting(SECOND_HAND);
        _hands = setting(HANDS);
        load();
        if (!_asleep) {
            sweep();
        }
    }

    function onHide() as Void {
        _timer.stop();
    }

    function onExitSleep() as Void {
        _asleep = false;
        load();
        sweep();
    }

    function onEnterSleep() as Void {
        _asleep = true;
        _timer.stop();
        WatchUi.requestUpdate();
    }

    // Eight steps a second, like an automatic movement. The system itself redraws once a second.
    private function sweep() as Void {
        if (_secondHand != 0) {
            return;
        }
        _secondOffset = System.getClockTime().sec * 1000 - System.getTimer();
        _timer.start(method(:tick), 125, true);
    }

    function tick() as Void {
        WatchUi.requestUpdate();
    }

    private function load() as Void {
        _is24Hour = System.getDeviceSettings().is24Hour;
        _battery = System.getSystemStats().battery.toNumber();

        var steps = ActivityMonitor.getInfo().steps;
        _steps = steps == null ? 0 : steps;
        _ringPart = ringValue();

        var clock = System.getClockTime();
        var now = clock.hour * 3600 + clock.min * 60;
        var sunrise = read(Complications.COMPLICATION_TYPE_SUNRISE) as Number?;
        var sunset = read(Complications.COMPLICATION_TYPE_SUNSET) as Number?;
        _sun = "--";
        _sunAngle = null;
        if (sunrise != null && sunset != null) {
            // Both are seconds since local midnight; the next one counts.
            _sunRises = now < sunrise || now >= sunset;
            var next = _sunRises ? sunrise : sunset;
            _sun = hourText(next / 3600) + ":" + (next / 60 % 60).format("%02d");
            if (setting(SUN) == 1) {
                // Its place on the 12 hour dial.
                _sunAngle = next * Math.PI / 21600;
            }
        }

        for (var i = 0; i < 3; i++) {
            _fields[i] = shownField(i);
        }
        for (var i = 0; i < 3; i++) {
            _values[i] = fieldValue(_fields[i]);
        }
        _placedMinute = -1;
    }

    // In percent, more than 100 beyond a goal.
    private function ringValue() as Number {
        var activity = ActivityMonitor.getInfo();
        switch (_ring) {
            case EMPTY:
                return 0;
            case Complications.COMPLICATION_TYPE_BATTERY:
                return _battery;
            case Complications.COMPLICATION_TYPE_STEPS:
                return percent(_steps, activity.stepGoal);
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED:
                return percent(activity.floorsClimbed, activity.floorsClimbedGoal);
            case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES:
                var minutes = activity.activeMinutesWeek;
                return percent(minutes == null ? null : minutes.total, activity.activeMinutesWeekGoal);
        }
        // Body Battery and stress run from 0 to 100.
        var value = read(_ring);
        return value instanceof Number ? value : 0;
    }

    private function percent(value as Number?, goal as Number?) as Number {
        return value == null || goal == null || goal == 0 ? 0 : 100 * value / goal;
    }

    private function ringColor() as Number {
        return _ring == Complications.COMPLICATION_TYPE_BATTERY && _battery < 20 ? 0xFF5A5F : _accent;
    }

    private function fieldValue(type as Number) as String {
        if (type == Complications.COMPLICATION_TYPE_HEART_RATE) {
            // Read on every redraw.
            return "";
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
            var hours = ActivityMonitor.getInfo().timeToRecovery;
            return hours == null ? "--" : hours + "h";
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
        if (type == Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE) {
            var unitLength = settings.distanceUnits == System.UNIT_STATUTE ? 1609.344 : 1000.0;
            return (value as Float / unitLength).format("%.1f");
        }
        return value instanceof String ? value : shorten(Math.round(value).toNumber()) + unit;
    }

    // 12840 becomes 12.8k, rounded down so that a goal never shows early.
    private function shorten(value as Number) as String {
        return value < 10000 ? value.toString() : value / 1000 + "." + value / 100 % 10 + "k";
    }

    private function hourText(hour as Number) as String {
        return _is24Hour ? hour.format("%02d") : ((hour + 11) % 12 + 1).toString();
    }

    private function read(type as Number) as Complications.Value? {
        var complication = complicationOf(type);
        return complication == null ? null : complication.value;
    }

    function onUpdate(screen as Dc) as Void {
        var dc = canvas(screen);
        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var minuteAngle = (today.min * 60 + today.sec) * Math.PI / 1800;
        var hourAngle = (today.hour % 12 * 60 + today.min) * Math.PI / 360;

        var day = DAYS[today.day_of_week as Number - 1] + " ";
        var number = today.day.toString();

        dc.setAntiAlias(true);

        if (_asleep) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            // Burn-in protection: a loop of 16 places within 4 px of the center, one step a minute.
            var x = C + (today.min % 16 - 8).abs() - 4;
            var y = C + ((today.min + 4) % 16 - 8).abs() - 4;
            dc.setPenWidth(4);
            for (var i = 0; i < 60; i += 5) {
                var mark = _marks[i];
                // 12 is longer, to see which way is up, and red with a low battery.
                dc.setColor(i == 0 && _battery < 20 ? 0xB23F42 : 0x70767C, Graphics.COLOR_TRANSPARENT);
                dc.drawLine(mark[0] + x - C, mark[1] + y - C + (i == 0 ? 20 : 0), mark[2] + x - C, mark[3] + y - C);
            }
            dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
            var shift = freeShift(3, 364, 120, hourAngle, today.min);
            text(dc, x + 137, y + (shift == null ? 0 : shift), _aodDateFont, day + number,
                Graphics.TEXT_JUSTIFY_CENTER);
            drawHand(dc, turn(HOUR, hourAngle, x, y), turn(HOUR_ROOT, hourAngle, x, y), DIM, 0x4A4A4A);
            drawHand(dc, turn(MINUTE, minuteAngle, x, y), turn(MINUTE_ROOT, minuteAngle, x, y), DIM, 0x4A4A4A);
            fillColor(dc, DIM);
            dc.fillCircle(x, y, 10);
            return;
        }

        // Also after load().
        var changed = _placedMinute != today.min;
        if (changed) {
            _placedMinute = today.min;
            for (var i = 0; i < 4; i++) {
                place(dc, i, hourAngle, today.min);
            }
        }
        for (var i = 0; i < 3; i++) {
            if (_fields[i] == Complications.COMPLICATION_TYPE_HEART_RATE) {
                var value = pulse();
                changed = changed || !value.equals(_values[i]);
                _values[i] = value;
            }
        }
        var face = _face;
        if (face == null) {
            _shown = "";
            updateFace(dc, day, number);
        } else {
            if (changed) {
                updateFace(canvas(face.getDc()), day, number);
            }
            dc.drawBitmap(0, 0, face);
        }

        drawHand(dc, turn(HOUR, hourAngle, C, C), turn(HOUR_ROOT, hourAngle, C, C), LIGHT, 0x808080);
        drawHand(dc, turn(MINUTE, minuteAngle, C, C), turn(MINUTE_ROOT, minuteAngle, C, C), LIGHT, 0x808080);
        fillColor(dc, LIGHT);
        dc.fillCircle(C, C, 14);

        if (_secondHand < 2) {
            var second = _secondHand == 1 ? today.sec * 1000 : (_secondOffset + System.getTimer()) % 60000;
            var ends = turn(SECOND, second * Math.PI / 30000, C, C);
            for (var i = 0; i < 2; i++) {
                dc.setColor(i == 0 ? Graphics.COLOR_BLACK : _accent, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(i == 0 ? 7 : 3);
                dc.drawLine(ends[0][0], ends[0][1], ends[1][0], ends[1][1]);
            }
            fillColor(dc, _accent);
            dc.fillCircle(C, C, 7);
        }
        fillColor(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(C, C, _secondHand < 2 ? 2 : 5);
    }

    // The only value that is read on every redraw.
    private function pulse() as String {
        var activity = Activity.getActivityInfo();
        var pulse = (activity == null ? null : activity.currentHeartRate) as Number?;
        if (pulse == null) {
            // Garmin's own field may still have one.
            pulse = read(Complications.COMPLICATION_TYPE_HEART_RATE) as Number?;
        }
        return pulse == null ? "--" : pulse.toString();
    }

    private function updateFace(dc as Canvas, day as String, number as String) as Void {
        dc.setAntiAlias(true);
        var shown = [_accent, ringColor(), _colored, _battery, _sunAngle].toString();
        if (!shown.equals(_shown)) {
            _shown = shown;
            _shownLit = -99;
            _shownSpots = ["", "", "", ""] as Array<String>;
            drawFace(dc);
        }
        var lit = _ringPart * 60 / 100;
        if (lit != _shownLit) {
            drawRing(dc, lit);
            _shownLit = lit;
        }
        for (var i = 0; i < 4; i++) {
            var spot = (i == 3 ? [day, number, shifts[3]]
                : [_fields[i], _values[i], shifts[i], _bare[i], _condition, _sunRises]).toString();
            if (!spot.equals(_shownSpots[i])) {
                _shownSpots[i] = spot;
                var band = BANDS[i];
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                // Rain and snow fall 5 pixels out of the band.
                dc.fillRectangle(band[0], band[1], band[2], band[3] + 5);
                if (i == 3) {
                    drawDate(dc, day, number);
                } else {
                    drawField(dc, i);
                }
            }
        }
    }

    // The minute ring lights up clockwise. Only the marks that change, then the sun on top.
    private function drawRing(dc as Canvas, lit as Number) as Void {
        // Darker next to silver.
        var unlit = _accent == 0xB4C0CC ? 0x50575E : 0x8A939B;
        for (var i = 1; i < 60; i++) {
            var on = i <= lit;
            var was = i <= _shownLit;
            if (i % 5 != 0 && (on != was || _shownLit == -99)) {
                if (was) {
                    drawMark(dc, i, Graphics.COLOR_BLACK, 7);
                }
                drawMark(dc, i, on ? ringColor() : unlit, on ? 4 : 3);
            }
        }

        // The next sunrise or sunset, where the hour hand will be.
        var sunAngle = _sunAngle;
        if (sunAngle != null) {
            var sunX = C + 215 * Math.sin(sunAngle).toFloat();
            var sunY = C - 215 * Math.cos(sunAngle).toFloat();
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(sunX, sunY, 10);
            dc.setColor(0xFFB020, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(sunX, sunY, 7);
        }
    }

    private function drawMark(dc as Canvas, index as Number, color as Number, width as Number) as Void {
        var mark = _marks[index];
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(width);
        dc.drawLine(mark[0], mark[1], mark[2], mark[3]);
    }

    private function drawFace(dc as Canvas) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 12; i++) {
            dc.fillPolygon(turn(HOUR_MARK, i * Math.PI / 6, C, C));
        }
        dc.fillCircle(195, 36, 4);
        dc.fillCircle(259, 36, 4);
        // The triangle's area is the battery, filled from its base.
        var batteryColor = _battery < 20 ? 0xFF5A5F : WHITE;
        dc.setColor(batteryColor, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[227, 27], [203, 67], [251, 67]] as Array<Point2D>);
        dc.setColor(0x1C2126, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[227, 35], [209, 64], [245, 64]] as Array<Point2D>);
        var empty = Math.sqrt(1 - _battery / 100.0).toFloat();
        dc.setColor(batteryColor, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [C - 18 * empty, 35 + 29 * empty], [C + 18 * empty, 35 + 29 * empty], [245, 64], [209, 64]
        ] as Array<Point2D>);

        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < NUMERALS.size(); i++) {
            var numeral = NUMERALS[i];
            text(dc, numeral[1], numeral[2], _numeralFont, numeral[0].toString(),
                Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    private function drawDate(dc as Canvas, day as String, number as String) as Void {
        var y = C + shifts[3];
        var left = 364 - dc.getTextWidthInPixels(day + number, _dataFont) / 2;
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        text(dc, left, y, _dataFont, day, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        text(dc, left + dc.getTextWidthInPixels(day, _dataFont), y, _dataFont, number,
            Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Left edge of a field in the middle of its place.
    private function fieldLeft(index as Number, width as Number) as Number {
        var x = SPOTS[index][0] - width / 2;
        // Five digits at 9 would run into the hour mark.
        return x < 32 ? 32 : x;
    }

    // The icon and the gap next to it.
    private function iconWidth(index as Number) as Number {
        return _bare[index] ? 0 : ICON_WIDTHS[FIELDS.indexOf(_fields[index])] + 8;
    }

    private function fieldWidth(dc as Canvas, index as Number, value as String) as Number {
        return dc.getTextWidthInPixels(value, _dataFont) + iconWidth(index);
    }

    // Finds the place of a field or the date (3) for this minute.
    private function place(dc as Canvas, index as Number, hourAngle as Decimal, minute as Number) as Void {
        var shift = null as Number?;
        if (index == 3) {
            shift = freeShift(3, 364, 120, hourAngle, minute);
        } else {
            // The heart rate changes within the minute.
            var pulse = _fields[index] == Complications.COMPLICATION_TYPE_HEART_RATE;
            for (var i = 0; i < 2 && shift == null; i++) {
                _bare[index] = i == 1;
                var width = fieldWidth(dc, index, pulse ? "000" : _values[index]);
                shift = freeShift(index, fieldLeft(index, width) + width / 2, width, hourAngle, minute);
            }
            // No room at all: in the middle and with its icon.
            _bare[index] = _bare[index] && shift != null;
        }
        shifts[index] = shift == null ? 0 : shift;
    }

    // The shortest way out of the hands' reach within this minute: sideways at 12 and 6, up or down at 9
    // and 3. Null if there is no room.
    private function freeShift(index as Number, x as Number, width as Number, hourAngle as Decimal,
            minute as Number) as Number? {
        if (_hands > 0) {
            return 0;
        }
        var upright = index % 2 == 1;
        var y = index == 3 ? C : SPOTS[index][1];
        // Half the size along the way and across it.
        var along = (upright ? 32 : width) / 2 + 1;
        var across = (upright ? width : 32) / 2 + 1;
        var band = BANDS[index];
        var from = upright ? band[1] - y + along : band[0] - x + along;
        var to = upright ? band[1] + band[3] - y - along : band[0] + band[2] - x - along;

        // What each hand blocks: from, to. The minute hand twice, now and a minute later.
        var blocked = [999, -999, 999, -999] as Array<Numeric>;
        for (var i = 0; i < 3; i++) {
            var angle = i == 0 ? hourAngle : (minute + i - 1) * Math.PI / 30;
            var hand = i == 0 ? HOUR : MINUTE;
            var tip = -hand[2][1];
            var shoulder = -hand[1][1];
            var sin = Math.sin(angle).toFloat();
            var cos = Math.cos(angle).toFloat();
            var slot = i == 0 ? 0 : 2;
            for (var at = tip; at > 20; at -= 6) {
                // Half the hand's width there and a gap of 5.
                var reach = 5 + hand[3][0] * (at < shoulder ? at.toFloat() / shoulder
                    : (tip - at).toFloat() / (tip - shoulder));
                var handX = C + at * sin - x;
                var handY = C - at * cos - y;
                var side = upright ? handX : handY;
                if (side.abs() < across + reach) {
                    var middle = upright ? handY : handX;
                    if (middle - along - reach < blocked[slot]) {
                        blocked[slot] = middle - along - reach;
                    }
                    if (middle + along + reach > blocked[slot + 1]) {
                        blocked[slot + 1] = middle + along + reach;
                    }
                }
            }
        }

        var best = 999;
        for (var i = -1; i < 4; i++) {
            // Away from the hand: down to the next whole pixel at its start, up at its end.
            var shift = i < 0 ? 0 : (i % 2 == 0 ? Math.floor(blocked[i]) : Math.ceil(blocked[i])).toNumber();
            if (shift >= from && shift <= to && shift.abs() < best.abs()
                    && (shift <= blocked[0] || shift >= blocked[1])
                    && (shift <= blocked[2] || shift >= blocked[3])) {
                best = shift;
            }
        }
        return best == 999 ? null : best;
    }

    private function drawField(dc as Canvas, index as Number) as Void {
        var value = _values[index];
        var icon = iconWidth(index);
        var upright = index == 1;
        var x = fieldLeft(index, fieldWidth(dc, index, value)) + (upright ? 0 : shifts[index]);
        var y = SPOTS[index][1] + (upright ? shifts[index] : 0);
        if (icon > 0) {
            drawIcon(dc, x + (icon - 8) / 2, y + 13, _fields[index]);
        }
        var low = _battery < 20 && _fields[index] == Complications.COMPLICATION_TYPE_BATTERY;
        dc.setColor(low ? 0xFF5A5F : WHITE, Graphics.COLOR_TRANSPARENT);
        text(dc, x + icon, y, _dataFont, value, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // y is the middle of the capitals, which is the middle of Roboto's line.
    private function text(dc as Canvas, x as Number, y as Number, font as FontType, value as String,
            justify as Number) as Void {
        dc.drawText(x, y, font, value, justify | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function turn(points as Array<Array<Number> >, angle as Decimal, x as Number,
            y as Number) as Array<Point2D> {
        var sin = Math.sin(angle).toFloat();
        var cos = Math.cos(angle).toFloat();
        var turned = [] as Array<Point2D>;
        for (var i = 0; i < points.size(); i++) {
            var point = points[i];
            turned.add([x + point[0] * cos - point[1] * sin, y + point[0] * sin + point[1] * cos] as Point2D);
        }
        return turned;
    }

    private function outline(dc as Canvas, points as Array<Point2D>, width as Number) as Void {
        dc.setPenWidth(width);
        for (var i = 0; i < points.size(); i++) {
            var next = points[(i + 1) % points.size()];
            dc.drawLine(points[i][0], points[i][1], next[0], next[1]);
        }
    }

    // setFill() overrides setColor() for all later fills, so it is used only with see-through hands.
    private function fillColor(dc as Canvas, color as Number) as Void {
        if (_hands == 1) {
            dc.setFill(0xFF000000 | color);
        } else {
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        }
    }

    // A black edge, a blade in a light frame and a solid root. A see-through blade has 20 % of the frame's color.
    private function drawHand(dc as Canvas, points as Array<Point2D>, root as Array<Point2D>, frame as Number,
            fill as Number) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        outline(dc, points, 7);
        if (_hands == 1) {
            dc.setFill(0x33000000 | frame);
        } else {
            dc.setColor(fill, Graphics.COLOR_TRANSPARENT);
        }
        dc.fillPolygon(points);
        dc.setColor(frame, Graphics.COLOR_TRANSPARENT);
        outline(dc, points, 4);
        fillColor(dc, frame);
        dc.fillPolygon(root);
    }

    // x is the icon's center, y its lower edge.
    private function drawIcon(dc as Canvas, x as Number, y as Number, type as Number) as Void {
        dc.setColor(ICON, Graphics.COLOR_TRANSPARENT);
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
            case Complications.COMPLICATION_TYPE_STEPS:
                tint(dc, _accent, ICON);
                polygon(dc, x, y, SHOE);
                dc.fillRectangle(x - 16, y - 4, 32, 4);
                break;
            case Complications.COMPLICATION_TYPE_BODY_BATTERY:
                tint(dc, 0x5CC4FF, ICON);
                dc.fillCircle(x, y - 22, 5);
                dc.fillRoundedRectangle(x - 10, y - 16, 20, 18, 6);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y - 8, BOLT);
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
                tint(dc, 0x5CC4FF, ICON);
                dc.fillRectangle(x - 8, y - 27, 3, 5);
                dc.fillRectangle(x + 5, y - 27, 3, 5);
                dc.fillRoundedRectangle(x - 13, y - 24, 26, 25, 4);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x - 10, y - 17, 20, 2);
                dc.fillRectangle(x + 2, y - 10, 6, 6);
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
                dc.setColor(ICON_DIM, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, MOUNTAIN);
                dc.setColor(ICON, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, SNOW);
                break;
            case Complications.COMPLICATION_TYPE_BATTERY:
                if (_battery < 20) {
                    dc.setColor(0xFF5A5F, Graphics.COLOR_TRANSPARENT);
                }
                dc.fillRoundedRectangle(x - 16, y - 20, 28, 16, 4);
                dc.fillRectangle(x + 14, y - 15, 3, 6);
                break;
        }
    }

    private function polygon(dc as Canvas, x as Number, y as Number, points as Array<Point2D>) as Void {
        var transform = new Graphics.AffineTransform();
        transform.translate(x.toFloat(), y.toFloat());
        dc.fillPolygon(transform.transformPoints(points));
    }

    private function tint(dc as Canvas, color as Number, neutral as Number) as Void {
        dc.setColor(_colored ? color : neutral, Graphics.COLOR_TRANSPARENT);
    }

    private function drawWeather(dc as Canvas, x as Number, y as Number) as Void {
        // What falls from the cloud: 1 lightning, 2 snow, 3 rain.
        var fall = 0;
        switch (_condition) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_FAIR:
                dc.setColor(ICON, Graphics.COLOR_TRANSPARENT);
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
        dc.setColor(ICON, Graphics.COLOR_TRANSPARENT);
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

function font(face as String, size as Number) as VectorFont {
    return Graphics.getVectorFont({:face => face, :size => toScreen(size)}) as VectorFont;
}
