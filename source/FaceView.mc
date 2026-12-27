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

// Coordinates are absolute pixels of the fr965 (454 x 454), its only target.
class FaceView extends WatchUi.WatchFace {
    private const C = 227;
    private const WHITE = 0xEEF1F3;
    private const RED = 0xFF4A3D;
    // Dimmer than the hands, the time comes first.
    private const PLATE = 0xAEB6BE;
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

    private const SECOND = [[0, 40], [0, -212]] as Array<Array<Number> >;

    // In the order of FIELDS.
    private const ICON_WIDTHS = [32, 30, 30, 22, 32, 20, 26, 22, 28, 26, 26, 28, 26, 18, 30, 33] as Array<Number>;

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

    // Garmin's scalable system fonts, nothing is bundled.
    private var _numeralFont as FontType;
    private var _dataFont as FontType;
    private var _dateFont as FontType;
    private var _aodDateFont as FontType;

    // Ends of the 60 minute marks.
    private var _marks as Array<Array<Float> > = [] as Array<Array<Float> >;

    // Everything but the hands and the heart rate, redrawn only with new data and at midnight.
    // Null if there is no graphics memory, then it is drawn every time.
    private var _face as BufferedBitmap? = null;
    private var _faceDay as Number = 0;
    // What it shows, to notice new data.
    private var _shown as String = "";
    // The date window while a hand is over it.
    private var _window as BufferedBitmap? = null;
    // The three fields while a hand is over them, redrawn once a second.
    private var _spots as Array<BufferedBitmap> = [] as Array<BufferedBitmap>;
    private var _spotSecond as Number = -1;

    // 0 sweeping, 1 ticking, 2 off.
    private var _secondHand as Number = 0;
    // Moves the sweeping second hand while awake.
    private var _timer as Timer.Timer = new Timer.Timer();
    // Added to System.getTimer() this is the time within the minute in milliseconds.
    private var _secondOffset as Number = 0;

    private var _accent as Number = 0;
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
        _dateFont = font("RobotoCondensedBold", 36);
        _aodDateFont = font("RobotoCondensedRegular", 43);
        for (var i = 0; i < 60; i++) {
            var x = Math.sin(i * Math.PI / 30).toFloat();
            var y = -Math.cos(i * Math.PI / 30).toFloat();
            var inner = i % 5 == 0 ? 207 : 213;
            _marks.add([C + inner * x, C + inner * y, C + 223 * x, C + 223 * y] as Array<Float>);
        }
        try {
            _face = Graphics.createBufferedBitmap({:width => 454, :height => 454}).get() as BufferedBitmap;
            _window = Graphics.createBufferedBitmap({:width => 116, :height => 42}).get() as BufferedBitmap;
            for (var i = 0; i < 3; i++) {
                _spots.add(Graphics.createBufferedBitmap({:width => 144, :height => 44}).get() as BufferedBitmap);
            }
        } catch (e instanceof Lang.Exception) {
            _face = null;
            _spots = [] as Array<BufferedBitmap>;
        }
    }

    function onShow() as Void {
        _ring = setting(RING);
        _accent = ACCENTS[setting(ACCENT)];
        _secondHand = setting(SECOND_HAND);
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
            // Its place on the 12 hour dial.
            _sunAngle = next * Math.PI / 21600;
        }

        for (var i = 0; i < 3; i++) {
            _fields[i] = shownField(i);
        }
        for (var i = 0; i < 3; i++) {
            _values[i] = fieldValue(_fields[i]);
        }

        // Waking up is much faster if the face can stay as it is.
        var shown = [_battery, _ring, _ringPart, _accent, _condition, _sun, _sunRises, _fields, _values].toString();
        if (!shown.equals(_shown)) {
            _shown = shown;
            _faceDay = 0;
        }
        _spotSecond = -1;
    }

    // In percent, more than 100 beyond a goal.
    private function ringValue() as Number {
        var activity = ActivityMonitor.getInfo();
        switch (_ring) {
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

    // The ring has the color of the icon for the same value.
    private function ringColor() as Number {
        switch (_ring) {
            case Complications.COMPLICATION_TYPE_BATTERY:
                return _battery < 20 ? 0xFF5A5F : WHITE;
            case Complications.COMPLICATION_TYPE_BODY_BATTERY:
                return 0x5CC4FF;
            case Complications.COMPLICATION_TYPE_STRESS:
                return 0xFFB020;
            case Complications.COMPLICATION_TYPE_FLOORS_CLIMBED:
                return 0xB79BFF;
            case Complications.COMPLICATION_TYPE_INTENSITY_MINUTES:
                return 0xA8E34B;
        }
        return _accent;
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
            return _steps.toString();
        }
        if (type == Complications.COMPLICATION_TYPE_BATTERY) {
            return _battery + "%";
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
            dc.setColor(0x70767C, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(4);
            for (var i = 0; i < 60; i += 5) {
                var mark = _marks[i];
                dc.drawLine(mark[0] + x - C, mark[1] + y - C, mark[2] + x - C, mark[3] + y - C);
            }
            var hour = turn(HOUR, hourAngle, x, y);
            var hourRoot = turn(HOUR_ROOT, hourAngle, x, y);
            var minute = turn(MINUTE, minuteAngle, x, y);
            var minuteRoot = turn(MINUTE_ROOT, minuteAngle, x, y);
            drawSolidHand(dc, hour, hourRoot, DIM, 0x4A4A4A);
            drawSolidHand(dc, minute, minuteRoot, DIM, 0x4A4A4A);
            dc.fillCircle(x, y, 10);
            // The date lies on the hands, a black edge sets it apart.
            drawEdge(dc, x + 138, y, _aodDateFont, day + number, Graphics.TEXT_JUSTIFY_CENTER);
            dc.setColor(DIM, Graphics.COLOR_TRANSPARENT);
            text(dc, x + 138, y, _aodDateFont, day + number, Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }

        var face = _face;
        if (face == null) {
            drawFace(dc, day, number);
        } else {
            if (_faceDay != today.day) {
                _faceDay = today.day as Number;
                drawFace(face.getDc(), day, number);
            }
            dc.drawBitmap(0, 0, face);
        }

        // The only value that is read on every redraw.
        var activity = Activity.getActivityInfo();
        var pulse = (activity == null ? null : activity.currentHeartRate) as Number?;
        for (var i = 0; i < 3; i++) {
            if (_fields[i] == Complications.COMPLICATION_TYPE_HEART_RATE) {
                _values[i] = pulse == null ? "--" : pulse.toString();
                drawField(dc, i, 0, 0);
            }
        }

        drawHand(dc, turn(HOUR, hourAngle, C, C), turn(HOUR_ROOT, hourAngle, C, C));
        drawHand(dc, turn(MINUTE, minuteAngle, C, C), turn(MINUTE_ROOT, minuteAngle, C, C));

        // Hands near 3 run on through the window, with the date on top. Off-screen, so setFill() cannot reach
        // the text. 0xD6DADE is what half-transparent white gives on PLATE.
        var window = _window;
        if (window != null && isNear(hourAngle, minuteAngle, Math.PI / 2, 0.88)) {
            var windowDc = window.getDc();
            windowDc.setAntiAlias(true);
            windowDc.setColor(PLATE, PLATE);
            windowDc.clear();
            var x = C - 306;
            var y = C - 206;
            drawSolidHand(windowDc, turn(HOUR, hourAngle, x, y), turn(HOUR_ROOT, hourAngle, x, y),
                0xFFFFFF, 0xD6DADE);
            drawSolidHand(windowDc, turn(MINUTE, minuteAngle, x, y), turn(MINUTE_ROOT, minuteAngle, x, y),
                0xFFFFFF, 0xD6DADE);
            drawDate(windowDc, 58, C - 206, day, number);
            dc.drawBitmap(306, 206, window);
        }

        // The same for the fields at 12, 9 and 6.
        for (var i = 0; i < _spots.size(); i++) {
            if (isNear(hourAngle, minuteAngle, -i * Math.PI / 2, i == 1 ? 0.82 : 0.64)) {
                var left = i == 1 ? 26 : 155;
                var top = SPOTS[i][1] - 22;
                if (_spotSecond != today.sec) {
                    drawSpot(_spots[i].getDc(), i, left, top, hourAngle, minuteAngle);
                }
                dc.drawBitmap(left, top, _spots[i]);
            }
        }
        _spotSecond = today.sec;

        // After the hands' setFill() fills ignore setColor(). 0xFFFFFFFF would be COLOR_TRANSPARENT.
        dc.setFill(0xFFFEFEFE);
        dc.fillCircle(C, C, 14);

        if (_secondHand < 2) {
            var second = _secondHand == 1 ? today.sec * 1000 : (_secondOffset + System.getTimer()) % 60000;
            var ends = turn(SECOND, second * Math.PI / 30000, C, C);
            for (var i = 0; i < 2; i++) {
                dc.setColor(i == 0 ? Graphics.COLOR_BLACK : RED, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(i == 0 ? 7 : 3);
                dc.drawLine(ends[0][0], ends[0][1], ends[1][0], ends[1][1]);
            }
            dc.setFill(0xFF000000 | RED);
            dc.fillCircle(C, C, 7);
        }
        dc.setFill(0xFF000000);
        dc.fillCircle(C, C, _secondHand < 2 ? 2 : 5);
    }

    private function drawFace(dc as Dc, day as String, number as String) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);

        // The minute ring lights up clockwise.
        var ringColor = ringColor();
        for (var i = 0; i < 60; i++) {
            if (i % 5 != 0) {
                var lit = i * 100 <= _ringPart * 60;
                dc.setColor(lit ? ringColor : 0x8A939B, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(lit ? 4 : 3);
                dc.drawLine(_marks[i][0], _marks[i][1], _marks[i][2], _marks[i][3]);
            }
        }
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

        dc.setColor(PLATE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(306, 206, 116, 42);
        drawDate(dc, 364, C, day, number);

        for (var i = 0; i < 3; i++) {
            if (_fields[i] != Complications.COMPLICATION_TYPE_HEART_RATE) {
                drawField(dc, i, 0, 0);
            }
        }
    }

    private function drawDate(dc as Dc, x as Number, y as Number, day as String, number as String) as Void {
        var left = x - dc.getTextWidthInPixels(day + number, _dateFont) / 2;
        dc.setColor(0x121518, Graphics.COLOR_TRANSPARENT);
        text(dc, left, y, _dateFont, day, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(0x9C1414, Graphics.COLOR_TRANSPARENT);
        text(dc, left + dc.getTextWidthInPixels(day, _dateFont), y, _dateFont, number,
            Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Whether a hand is close to a direction; limit is the cosine of the angle between them.
    private function isNear(hourAngle as Decimal, minuteAngle as Decimal, direction as Decimal,
            limit as Float) as Boolean {
        return Math.cos(hourAngle - direction) > limit || Math.cos(minuteAngle - direction) > limit;
    }

    // A field with the hands below it. 0x808080 is what half-transparent white gives on black.
    private function drawSpot(dc as Dc, index as Number, left as Number, top as Number, hourAngle as Decimal,
            minuteAngle as Decimal) as Void {
        var x = C - left;
        var y = C - top;
        dc.setAntiAlias(true);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        drawSolidHand(dc, turn(HOUR, hourAngle, x, y), turn(HOUR_ROOT, hourAngle, x, y), 0xFFFFFF, 0x808080);
        drawSolidHand(dc, turn(MINUTE, minuteAngle, x, y), turn(MINUTE_ROOT, minuteAngle, x, y),
            0xFFFFFF, 0x808080);
        drawField(dc, index, left, top);
    }

    // left and top are the origin of dc on the screen. Off-screen there may be a hand below, so the value
    // gets a black edge there.
    private function drawField(dc as Dc, index as Number, left as Number, top as Number) as Void {
        var value = _values[index];
        var icon = ICON_WIDTHS[FIELDS.indexOf(_fields[index])] + 8;
        var x = SPOTS[index][0] - (dc.getTextWidthInPixels(value, _dataFont) + icon) / 2;
        var y = SPOTS[index][1];
        // Five digits at 9 would run into the hour mark.
        x = (x < 32 ? 32 : x) - left;
        y -= top;
        if (left > 0) {
            drawEdge(dc, x + icon, y, _dataFont, value, Graphics.TEXT_JUSTIFY_LEFT);
        }
        drawIcon(dc, x + (icon - 8) / 2, y + 13, _fields[index]);
        var low = _battery < 20 && _fields[index] == Complications.COMPLICATION_TYPE_BATTERY;
        dc.setColor(low ? 0xFF5A5F : WHITE, Graphics.COLOR_TRANSPARENT);
        text(dc, x + icon, y, _dataFont, value, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Eight black copies around a text, to be drawn before it.
    private function drawEdge(dc as Dc, x as Number, y as Number, font as FontType, value as String,
            justify as Number) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 8; i++) {
            var angle = i * Math.PI / 4;
            text(dc, (x + 4 * Math.cos(angle)).toNumber(), (y + 4 * Math.sin(angle)).toNumber(), font, value,
                justify);
        }
    }

    // y is the middle of the capitals, which is the middle of Roboto's line.
    private function text(dc as Dc, x as Number, y as Number, font as FontType, value as String,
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

    private function outline(dc as Dc, points as Array<Point2D>, width as Number) as Void {
        dc.setPenWidth(width);
        for (var i = 0; i < points.size(); i++) {
            var next = points[(i + 1) % points.size()];
            dc.drawLine(points[i][0], points[i][1], next[0], next[1]);
        }
    }

    // See-through, so the data below stays readable: a white frame and a third of white
    // inside, solid only at the root.
    private function drawHand(dc as Dc, points as Array<Point2D>, root as Array<Point2D>) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        outline(dc, points, 7);
        dc.setFill(0x80FFFFFF);
        dc.fillPolygon(points);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        outline(dc, points, 4);
        dc.setFill(0xFFFEFEFE);
        dc.fillPolygon(root);
    }

    // The same hand for always-on and the date window. Without setFill(), which would spoil the text drawn after it.
    private function drawSolidHand(dc as Dc, points as Array<Point2D>, root as Array<Point2D>, frame as Number,
            fill as Number) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        outline(dc, points, 7);
        dc.setColor(fill, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(points);
        dc.setColor(frame, Graphics.COLOR_TRANSPARENT);
        outline(dc, points, 4);
        dc.fillPolygon(root);
    }

    // x is the icon's center, y its lower edge.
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
            case Complications.COMPLICATION_TYPE_STEPS:
                dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
                polygon(dc, x, y, SHOE);
                dc.fillRectangle(x - 16, y - 4, 32, 4);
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
            case Complications.COMPLICATION_TYPE_BATTERY:
                dc.setColor(_battery < 20 ? 0xFF5A5F : WHITE, Graphics.COLOR_TRANSPARENT);
                dc.fillRoundedRectangle(x - 16, y - 20, 28, 16, 4);
                dc.fillRectangle(x + 14, y - 15, 3, 6);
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

function font(face as String, size as Number) as VectorFont {
    return Graphics.getVectorFont({:face => face, :size => size}) as VectorFont;
}
