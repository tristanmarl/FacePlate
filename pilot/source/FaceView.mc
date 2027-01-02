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

// The dial with all that never changes. It is drawn when a face first needs it and copied from then on. It stays while
// the face is hidden, drawing it again takes long. The preview in the settings is a second face and shares
// it. Null on MIP and without graphics memory, then the surface is black.
var dialBack as BufferedBitmap? = null;

// Coordinates are pixels of a 454 x 454 display, Canvas.mc scales them for the other sizes.
class FaceView extends DataFace {
    private const C = 227;
    // Metal is lit from above: what faces up is LIGHT. Not 0xFFFFFF, with full alpha that would be COLOR_TRANSPARENT.
    private const LIGHT = 0xFEFEFE;
    private const SHADE = 0x8C9298;
    // Numerals, triangle and hands have luminous paint, which in always-on glows green (NIGHT) or stays as pale.
    private const LUME = 0xE4F3D3;
    // Date and values on AMOLED, calmer than numerals and hands. MIP needs the contrast of WHITE.
    private const DATA = 0xB8BEC4;
    // Luminous paint in always-on at its brightest, with the setting AOD_COLOR at 0.
    private const GLOW = 0x78FFA2;
    // The same with normal brightness.
    private const NIGHT = 0x46945E;
    // The date in always-on with the hands only.
    private const DIM = 0x9C9C9C;

    // The digits of the numerals and their centers. The triangle is at 12, the date at 3, a field at 9.
    private const NUMERALS = [
        [1, 315, 78], [2, 376, 141], [4, 376, 313], [5, 313, 376], [6, 227, 399],
        [7, 141, 376], [8, 78, 313], [1, 62, 141], [0, 89, 141], [1, 133, 78], [1, 153, 78]
    ] as Array<Array<Number> >;
    // The digits 0 to 8 as strokes with round ends, relative to their center: lines through points, then arcs
    // (y of the center, radius, from, to in degrees, counterclockwise). There is no 3 on the dial.
    private const DIGIT_LINES = [
        [[-10, -7, -10, 7], [10, -7, 10, 7]],
        [[-6, -11, 2, -17, 2, 17]],
        [[-10, -8, -10, -7], [7, 0, -10, 17, 10, 17]],
        [],
        [[2, -17, -10, 8, 10, 8], [4, -2, 4, 17]],
        [[9, -17, -8, -17, -9, 2], [-8, 13, -7, 14]],
        [[-10, -7, -10, 7], [8, -13, 7, -14]],
        [[-10, -17, 10, -17, -3, 17]],
        []
    ] as Array<Array<Array<Number> > >;
    private const DIGIT_ARCS = [
        [[-7, 10, 0, 180], [7, 10, 180, 360]],
        [],
        [[-7, 10, 315, 180]],
        [],
        [],
        [[7, 10, 215, 150]],
        [[-7, 10, 35, 180], [7, 10, 0, 360]],
        [],
        [[-9, 8, 0, 360], [7, 10, 0, 360]]
    ] as Array<Array<Array<Number> > >;

    // The hands, pointing to 12, relative to the center: outline, then the white root of see-through hands, which ends
    // before the data.
    private const HOUR = [[-6, 0], [-13, -87], [0, -118], [13, -87], [6, 0]] as Array<Array<Number> >;
    private const HOUR_ROOT = [[-6, 0], [-10, -45], [10, -45], [6, 0]] as Array<Array<Number> >;
    private const HOUR_LUME = [[-5, -37], [-9, -86], [0, -97], [9, -86], [5, -37]] as Array<Array<Number> >;
    private const MINUTE = [[-5, 0], [-10, -152], [0, -205], [10, -152], [5, 0]] as Array<Array<Number> >;
    private const MINUTE_ROOT = [[-5, 0], [-7, -72], [7, -72], [5, 0]] as Array<Array<Number> >;
    private const MINUTE_LUME = [[-3, -64], [-6, -151], [0, -184], [6, -151], [3, -64]] as Array<Array<Number> >;

    // Where the fields (top, left, bottom) and the date may move to: left, top, width, height.
    private const BANDS = [
        [106, 105, 253, 40], [30, 177, 200, 100], [95, 309, 264, 40], [302, 172, 124, 110]
    ] as Array<Array<Number> >;

    // The needle, then its counterweight.
    private const SECOND = [[0, 40], [0, -212], [0, 54], [0, 36]] as Array<Array<Number> >;
    private const SECOND_SHADOW = [[-2, 54], [-2, -212], [2, -212], [2, 54]] as Array<Array<Number> >;

    // Always-on glows green like luminous paint, otherwise its colors are those of the awake face.
    private var _lume as Boolean = true;
    // Garmin's scalable system fonts, nothing is bundled.
    private var _dataFont as FontType;
    private var _aodDateFont as FontType;
    // For weekdays that are longer than in English.
    private var _smallDateFont as FontType;

    // Ends of the 60 minute marks.
    private var _marks as Array<Array<Float> > = [] as Array<Array<Float> >;

    // Everything but the hands, only what changes is redrawn. Null if there is no graphics memory, then
    // everything is drawn every time.
    private var _face as BufferedBitmap? = null;
    private var _prepared as Boolean = false;
    // The Forerunner 165 and 70 cannot fill see-through: no shadows there, and see-through hands are only an outline.
    private var _alpha as Boolean = Graphics.Dc has :setFill;
    // What it shows: the fixed parts, the triangle, the lit marks of the ring (-99 is none drawn yet), fields and date.
    private var _shown as String = "";
    private var _shownTriangle as String = "";
    private var _shownLit as Number = -99;
    private var _shownSpots as Array<String> = ["", "", "", ""] as Array<String>;
    // The minute for which the fields and the date were moved out of the way of the hands.
    private var _placedMinute as Number = -1;
    // What each place was computed from, -1 for not yet.
    private var _placedFor as Array<Number> = [-1, -1, -1, -1] as Array<Number>;
    // Fields that have room beside the hands only without their icon.
    private var _bare as Array<Boolean> = [false, false, false] as Array<Boolean>;

    // 0 sweeping, 1 ticking, 2 off.
    private var _secondHand as Number = 0;
    // Setting HANDS: the data makes way only for 0, 1 is see-through.
    private var _hands as Number = 0;
    // The whole dial in always-on, not only hands and date.
    private var _wholeDial as Boolean = false;
    // _face shows the dial for always-on: black, with its paint only.
    private var _night as Boolean = false;
    // Moves the sweeping second hand while awake.
    private var _timer as Timer.Timer = new Timer.Timer();
    // Added to System.getTimer() this is the time within the minute in milliseconds.
    private var _secondOffset as Number = 0;

    // Complication types and percent of the minute ring and the triangle.
    private var _ring as Number = 0;
    private var _ringPart as Number = 0;
    private var _triangle as Number = 0;
    private var _trianglePart as Number = 0;
    // Whether unread notifications turn the triangle amber, and whether there are any.
    private var _notifyColor as Boolean = false;
    private var _unread as Boolean = false;
    private var _sunAngle as Decimal? = null;
    // Whether the second time zone has a marker, a triangle, and its angle.
    private var _zoneMarker as Boolean = false;
    private var _zoneAngle as Decimal? = null;
    private var _values as Array<String> = ["", "", ""] as Array<String>;

    // Complication types of the three fields.
    private var _fields as Array<Number> = [0, 0, 0] as Array<Number>;

    // The turned points of the hour (0) and the minute hand (1): shape, near shadow, far shadow, paint or root, each
    // made when first needed. turn() takes 1 ms on a watch, and a hand moves far less often than it is drawn.
    private var _turned as Array<Array<Array<Point2D>?> > = [[], []] as Array<Array<Array<Point2D>?> >;
    // The angle and the center they were turned for.
    private var _turnedAngle as Array<Decimal> = [-1.0, -1.0] as Array<Decimal>;
    private var _turnedCenter as Array<Number> = [0, 0] as Array<Number>;

    function initialize() {
        DataFace.initialize();
        _dataFont = font("RobotoCondensedBold", 43);
        _aodDateFont = font("RobotoCondensedRegular", 43);
        _smallDateFont = font("RobotoCondensedBold", 36);
        for (var i = 0; i < 60; i++) {
            var x = Math.sin(i * Math.PI / 30).toFloat();
            var y = -Math.cos(i * Math.PI / 30).toFloat();
            var inner = i % 5 == 0 ? 207 : 213;
            _marks.add([C + inner * x, C + inner * y, C + 223 * x, C + 223 * y] as Array<Float>);
        }
    }

    // The two pictures, on the first redraw that needs them. They stay while the face is hidden, see free(). The dial is
    // kept for good, so it is the daylight one: _night is false until after the first call of this, also in always-on.
    private function prepare() as Void {
        try {
            _face = bitmap();
            if (!MIP && dialBack == null) {
                var back = bitmap();
                var dc = canvas(back.getDc());
                dc.setAntiAlias(true);
                drawSurface(dc);
                // A thin line between ring and dial.
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(3);
                dc.drawCircle(C, C, 200);
                drawDial(dc);
                dialBack = back;
            }
        } catch (e instanceof Lang.Exception) {
            // Works without them.
        }
    }

    function onShow() as Void {
        // shifts is shared with the preview, another face may have moved them.
        _placedFor = [-1, -1, -1, -1] as Array<Number>;
        loadLook();
        _ring = setting(RING);
        _triangle = setting(TRIANGLE);
        _notifyColor = setting(NOTIFY_COLOR) == 1;
        _zoneMarker = setting(ZONE_MARKER) == 1;
        _secondHand = setting(SECOND_HAND);
        _hands = setting(HANDS);
        // See-through hands have a root instead of paint.
        _turnedAngle = [-1.0, -1.0] as Array<Decimal>;
        _wholeDial = setting(ALWAYS_ON) == 1;
        _lume = setting(AOD_COLOR) == 0;
        load();
        // Being tried out in the settings.
        if (triedIndex == ALWAYS_ON || triedIndex == AOD_COLOR || triedIndex == BRIGHTNESS) {
            onEnterSleep();
        }
        if (!_asleep) {
            sweep();
        }
    }

    // The pictures of dial and face stay, coming back draws only what has changed.
    function onHide() as Void {
        _timer.stop();
        // Without memory for one of them, the next redraw tries again.
        if (_face == null || (!MIP && dialBack == null)) {
            free();
        }
    }

    // The face's own picture. The preview frees it when it closes: it is a second face.
    function free() as Void {
        _face = null;
        _shown = "";
        _prepared = false;
        // prepare() draws the dial for daylight.
        _night = false;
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
        loadData();
        _ringPart = percentOf(_ring);
        fillTriangle(_triangle);
        _unread = hasUnread();

        // Its place on the 12 hour dial.
        var next = _nextSun;
        _sunAngle = next == null || setting(SUN) == 0 ? null : next * Math.PI / 21600;

        for (var i = 0; i < 3; i++) {
            _fields[i] = shownFieldFor(i, _battery);
        }
        for (var i = 0; i < 3; i++) {
            _values[i] = fieldValue(_fields[i]);
        }
        _placedMinute = -1;
    }

    // Without a value it is a plain full triangle.
    private function fillTriangle(type as Number) as Void {
        var part = type == EMPTY ? 100 : percentOf(type);
        _trianglePart = part < 0 ? 0 : (part > 100 ? 100 : part);
    }

    // Only read when the setting is on.
    private function hasUnread() as Boolean {
        if (!_notifyColor) {
            return false;
        }
        var count = read(Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT);
        return count instanceof Number && count > 0;
    }

    // For always-on with the hands only, once a minute: the triangle is all the data there. A low battery takes it, as
    // it takes the top field while awake.
    protected function loadTriangle() as Void {
        _battery = System.getSystemStats().battery.toNumber();
        var type = _battery < 20 ? Complications.COMPLICATION_TYPE_BATTERY as Number : _triangle;
        if (type == Complications.COMPLICATION_TYPE_STEPS || type == Complications.COMPLICATION_TYPE_FLOORS_CLIMBED
                || type == Complications.COMPLICATION_TYPE_INTENSITY_MINUTES) {
            var activity = ActivityMonitor.getInfo();
            _activity = activity;
            var steps = activity.steps;
            _steps = steps == null ? 0 : steps;
        }
        fillTriangle(type);
        _unread = hasUnread();
    }

    private function ringColor() as Number {
        return alert(_ring, _accent);
    }

    // The dots next to the triangle: amber with unread notifications.
    protected function dotColor(handsOnly as Boolean) as Number {
        if (handsOnly) {
            return _unread ? (_bright ? AMBER : mix(AMBER, 0x000000, 30)) : glow(LUME);
        }
        return _unread ? AMBER : paint();
    }

    // Its outline: as the dots, but red for a low battery wins.
    protected function triangleColor(handsOnly as Boolean) as Number {
        if (handsOnly) {
            return _battery < 20 ? 0xB23F42 : dotColor(true);
        }
        return alert(_triangle, dotColor(false));
    }

    function onUpdate(screen as Dc) as Void {
        followScreen();
        var dc = canvas(screen);
        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var minuteAngle = (today.min * 60 + today.sec) * Math.PI / 1800;
        var hourAngle = (today.hour % 12 * 60 + today.min) * Math.PI / 360;

        var number = today.day.toString();

        dc.setAntiAlias(true);

        var dim = _asleep && !MIP;
        var x = C;
        var y = C;
        if (dim) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            // Burn-in protection: a loop of 16 places within 4 px of the center, one step a minute.
            x += (today.min % 16 - 8).abs() - 4;
            y += ((today.min + 4) % 16 - 8).abs() - 4;
        }
        // Always-on with the hands only needs no pictures.
        if (!_prepared && !(dim && !_wholeDial)) {
            _prepared = true;
            prepare();
        }
        var face = _face;
        if (dim && (!_wholeDial || face == null)) {
            loadTriangle();
            drawNightMarks(dc, x, y);
            dc.setColor(_bright ? WHITE : DIM, Graphics.COLOR_TRANSPARENT);
            var shift = freeShift(3, 364, 120, hourAngle, today.min);
            var date = dayName(today) + number;
            text(dc, x + 137, y + (shift == null ? 0 : shift), dateFont(dc, date, _aodDateFont), date,
                Graphics.TEXT_JUSTIFY_CENTER);
            drawHand(dc, 0, HOUR, HOUR_ROOT, HOUR_LUME, hourAngle, x, y, dim);
            drawHand(dc, 1, MINUTE, MINUTE_ROOT, MINUTE_LUME, minuteAngle, x, y, dim);
            drawNightCap(dc, x, y);
            return;
        }

        if (_asleep) {
            // Visible all day and drawn once a minute, so the data has to keep up.
            load();
        }
        // Also after load().
        var changed = _placedMinute != today.min;
        if (changed) {
            _placedMinute = today.min;
            var offset = _zoneOffset;
            _zoneAngle = !_zoneMarker || offset == null ? null
                : zoneMark(Time.now().value() + offset) * Math.PI / 30;
            for (var i = 0; i < 3; i++) {
                if (_fields[i] == TIME || _fields[i] == ZONE_TIME) {
                    _values[i] = fieldValue(_fields[i]);
                }
            }
            for (var i = 0; i < 4; i++) {
                place(dc, i, hourAngle, today);
            }
        }
        for (var i = 0; i < 3; i++) {
            if (_fields[i] == Complications.COMPLICATION_TYPE_HEART_RATE) {
                var value = pulse();
                changed = changed || !value.equals(_values[i]);
                _values[i] = value;
            }
        }
        _night = dim;
        if (face == null) {
            _shown = "";
            updateFace(dc, dayName(today), number);
        } else {
            if (changed) {
                updateFace(canvas(face.getDc()), dayName(today), number);
            }
            if (dim) {
                // The tint multiplies every color: GLOW becomes NIGHT, LUME as much darker.
                dc.drawBitmap2(x - C, y - C, face, {:tintColor => 0x949494});
                if (_bright) {
                    // Once more, past the tint.
                    drawDate(dc, x - C, y - C, dayName(today), number);
                }
            } else {
                dc.drawBitmap(0, 0, face);
            }
        }

        drawHand(dc, 0, HOUR, HOUR_ROOT, HOUR_LUME, hourAngle, x, y, dim);
        drawHand(dc, 1, MINUTE, MINUTE_ROOT, MINUTE_LUME, minuteAngle, x, y, dim);
        if (dim) {
            drawNightCap(dc, x, y);
        } else {
            // A cap, lit like the hands.
            fillColor(dc, Graphics.COLOR_BLACK);
            dc.fillCircle(x, y, 16);
            fillColor(dc, SHADE);
            dc.fillCircle(x, y, 14);
            fillColor(dc, LIGHT);
            dc.fillCircle(x, y - 2, 12);
        }

        var withSeconds = _secondHand < 2 && !_asleep;
        if (withSeconds) {
            var second = _secondHand == 1 ? today.sec * 1000 : (_secondOffset + System.getTimer()) % 60000;
            var angle = second * Math.PI / 30000;
            if (!MIP && _alpha) {
                dc.setFill(0x60000000);
                dc.fillPolygon(turn(SECOND_SHADOW, angle, C + 3, C + 7));
            }
            var ends = turn(SECOND, angle, C, C);
            for (var i = 0; i < 4; i++) {
                dc.setColor(i < 2 ? Graphics.COLOR_BLACK : _accent, Graphics.COLOR_TRANSPARENT);
                var part = i % 2 * 2;
                dc.setPenWidth((part == 0 ? 3 : 8) + (i < 2 ? 4 : 0));
                dc.drawLine(ends[part][0], ends[part][1], ends[part + 1][0], ends[part + 1][1]);
            }
            fillColor(dc, _accent);
            dc.fillCircle(C, C, 7);
        }
        fillColor(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(x, y, withSeconds ? 2 : 5);
    }

    // The marks of always-on with the hands only, as bright as the hands. Heavy at the quarters and with the triangle
    // of the dial at 12, to see which way is up with a tilted wrist.
    private function drawNightMarks(dc as Canvas, x as Number, y as Number) as Void {
        var color = glow(LUME);
        for (var i = 0; i < 12; i++) {
            var mark = _marks[i * 5];
            var sin = (mark[2] - C) / 223;
            var cos = (mark[3] - C) / 223;
            var quarter = i % 3 == 0;
            // Short at 12 and 3, next to the triangle and the date.
            var inner = i == 0 || i == 3 ? 209 : (quarter ? 195 : 207);
            // The ends are round and stay on the screen when the face moves.
            var outer = quarter ? 218 : 220;
            dc.setPenWidth(quarter ? 9 : 5);
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(x + inner * sin, y + inner * cos, x + outer * sin, y + outer * cos);
        }
        fillColor(dc, dotColor(true));
        dc.fillCircle(x - 32, y - 191, 4);
        dc.fillCircle(x + 32, y - 191, 4);
        fillColor(dc, triangleColor(true));
        dc.fillPolygon([[x, y - 200], [x - 24, y - 160], [x + 24, y - 160]] as Array<Point2D>);
        if (_unread && _battery >= 20) {
            fillColor(dc, color);
            dc.fillPolygon(innerPart(x, y, 0));
        }
        if (_trianglePart < 100) {
            fillColor(dc, Graphics.COLOR_BLACK);
            dc.fillPolygon(innerPart(x, y, _trianglePart));
        }
    }

    // What a value leaves empty inside the outline of the triangle, from its top: it fills by area. 0 is all of the
    // inside. x and y are the center of the face.
    private function innerPart(x as Number, y as Number, part as Number) as Array<Point2D> {
        var empty = Math.sqrt(1 - part / 100.0).toFloat();
        return [
            [x, y - 192], [x - 18 * empty, y - 192 + 29 * empty], [x + 18 * empty, y - 192 + 29 * empty]
        ] as Array<Point2D>;
    }

    // There is room for 120 pixels, the widest English date.
    private function dateFont(dc as Canvas, date as String, font as FontType) as FontType {
        return dc.getTextWidthInPixels(date, font) > 120 ? _smallDateFont : font;
    }

    private function updateFace(dc as Canvas, day as String, number as String) as Void {
        dc.setAntiAlias(true);
        var shown = [_accent, ringColor(), _colored, _sunAngle, _zoneAngle, _phoneLost, _night, _lume].toString();
        var lit = _ringPart * 60 / 100;
        // The marks of the ring only light up one by one, for fewer of them everything is new.
        if (!shown.equals(_shown) || lit < _shownLit) {
            _shown = shown;
            _shownTriangle = "";
            _shownLit = -99;
            _shownSpots = ["", "", "", ""] as Array<String>;
            drawFace(dc);
        }
        var triangle = [_trianglePart, triangleColor(false), dotColor(false)].toString();
        if (!triangle.equals(_shownTriangle)) {
            _shownTriangle = triangle;
            drawTriangle(dc);
        }
        if (lit != _shownLit) {
            drawRing(dc, lit);
            _shownLit = lit;
        }
        for (var i = 0; i < 4; i++) {
            var spot = (i == 3 ? [day, number, shifts[3]]
                : [_fields[i], _values[i], shifts[i], _bare[i], _condition, _sunRises,
                    _fields[i] == WIND ? _windBearing : null]).toString();
            if (!spot.equals(_shownSpots[i])) {
                _shownSpots[i] = spot;
                var band = BANDS[i];
                // Rain and snow fall 5 pixels out of the band.
                clean(dc, band[0], band[1], band[2], band[3] + 5);
                if (i == 3) {
                    drawDate(dc, 0, 0, day, number);
                } else {
                    drawField(dc, i);
                }
            }
        }
    }

    // The minute ring lights up clockwise. Only the marks that change, then sun and time zone on top.
    private function drawRing(dc as Canvas, lit as Number) as Void {
        // Darker next to silver.
        var unlit = _accent == 0xB4C0CC ? 0x50575E : 0x8A939B;
        // In the simulator a line takes 1 ms after setPenWidth() and a quarter of that after setColor(), so the lit
        // marks come first and the pen changes once.
        dc.setPenWidth(4);
        for (var i = 1; i < 60; i++) {
            var on = i <= lit;
            if (i == lit + 1) {
                dc.setPenWidth(3);
            }
            if (i % 5 != 0 && (on != (i <= _shownLit) || _shownLit == -99)) {
                var mark = _marks[i];
                if (_shownLit != -99) {
                    // Otherwise the soft edge of the unlit mark stays.
                    clean(dc, ((mark[0] + mark[2]) / 2).toNumber() - 10, ((mark[1] + mark[3]) / 2).toNumber() - 10,
                        20, 20);
                }
                dc.setColor(on ? ringColor() : unlit, Graphics.COLOR_TRANSPARENT);
                dc.drawLine(mark[0], mark[1], mark[2], mark[3]);
            }
        }

        // The next sunrise or sunset, where the hour hand will be.
        var sunAngle = _sunAngle;
        if (sunAngle != null) {
            var sunX = C + 215 * Math.sin(sunAngle).toFloat();
            var sunY = C - 215 * Math.cos(sunAngle).toFloat();
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(sunX, sunY, 10);
            dc.setColor(AMBER, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(sunX, sunY, 7);
        }

        // The second time zone, where its hour hand would be.
        var zoneAngle = _zoneAngle;
        if (zoneAngle != null) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(turn([[-14, -227], [14, -227], [0, -200]] as Array<Array<Number> >, zoneAngle, C, C));
            dc.setColor(LIGHT, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(turn([[-10, -225], [10, -225], [0, -204]] as Array<Array<Number> >, zoneAngle, C, C));
        }
    }

    private function drawFace(dc as Canvas) as Void {
        var back = dialBack;
        if (_night || back == null) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            drawDial(dc);
        } else {
            dc.drawBitmap(0, 0, back);
        }
        if (_phoneLost) {
            drawPhoneLost(dc, C, 100);
        }
    }

    // The empty dial again, before something new is drawn there.
    private function clean(dc as Canvas, x as Number, y as Number, width as Number, height as Number) as Void {
        var back = dialBack;
        if (_night || back == null) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y, width, height);
        } else {
            dc.setClip(x, y, width, height);
            dc.drawBitmap(0, 0, back);
            dc.clearClip();
        }
    }

    // The color of the luminous paint.
    private function paint() as Number {
        return _night ? (_lume ? GLOW : LUME) : (MIP ? WHITE : LUME);
    }

    // In always-on the tint makes it darker, so it starts from WHITE.
    private function dataColor() as Number {
        return MIP || _night ? WHITE : DATA;
    }

    // Gray icons are darker than the values, for the same reason only while awake on AMOLED.
    protected function shade(color as Number) as Number {
        return !MIP && !_night && (color == ICON || color == ICON_DIM) ? mix(color, 0x000000, 15) : color;
    }

    // The hands in always-on, color is theirs while awake.
    private function glow(color as Number) as Number {
        if (_lume) {
            return _bright ? GLOW : NIGHT;
        }
        // As much darker as NIGHT is than GLOW.
        return _bright ? color : mix(color, 0x000000, 42);
    }

    // Hour marks and numerals.
    private function drawDial(dc as Canvas) as Void {
        // Solid hour marks in the paint of the numerals: bars at the quarters, squares between them.
        var sun = _sunAngle;
        var zone = _zoneAngle;
        dc.setColor(paint(), Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 12; i++) {
            var angle = i * Math.PI / 6;
            // In always-on a mark that the sun or the time zone would cut is left out.
            if (!_night || (sun == null || Math.cos(sun - angle) < 0.997)
                    && (zone == null || Math.cos(zone - angle) < 0.997)) {
                var inner = i % 3 == 0 ? -203 : -211;
                dc.fillPolygon(turn([[-6, inner], [6, inner], [6, -223], [-6, -223]] as Array<Array<Number> >, angle,
                    C, C));
            }
        }

        for (var i = 0; i < NUMERALS.size(); i++) {
            drawDigit(dc, NUMERALS[i][0], NUMERALS[i][1], NUMERALS[i][2]);
        }
    }

    // Not a font: none that all watches have looks like the numerals of a pilot's watch. The color is set again for
    // each stroke, without it a stroke on a bitmap takes much longer in the simulator.
    private function drawDigit(dc as Canvas, digit as Number, x as Number, y as Number) as Void {
        dc.setPenWidth(7);
        var lines = DIGIT_LINES[digit];
        for (var i = 0; i < lines.size(); i++) {
            var line = lines[i];
            for (var j = 0; j < line.size() - 2; j += 2) {
                dc.setColor(paint(), Graphics.COLOR_TRANSPARENT);
                dc.drawLine(x + line[j], y + line[j + 1], x + line[j + 2], y + line[j + 3]);
            }
        }
        var arcs = DIGIT_ARCS[digit];
        for (var i = 0; i < arcs.size(); i++) {
            var arc = arcs[i];
            dc.setColor(paint(), Graphics.COLOR_TRANSPARENT);
            dc.drawArc(x, y + arc[0], arc[1], Graphics.ARC_COUNTER_CLOCKWISE, arc[2], arc[3]);
        }
    }

    // Its area is the value, emptied from the top. Luminous paint in a steel frame, with a dot on each side.
    protected function drawTriangle(dc as Canvas) as Void {
        var points = [[227, 27], [203, 67], [251, 67]] as Array<Point2D>;
        clean(dc, 201, 25, 52, 44);
        dc.setColor(triangleColor(false), Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(points);
        if (!MIP && !_night) {
            dc.setColor(0xAEB5BB, Graphics.COLOR_TRANSPARENT);
            outline(dc, points, 2);
        }
        if (_unread) {
            dc.setColor(alert(_triangle, paint()), Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(innerPart(C, C, 0));
        }
        if (_trianglePart < 100) {
            dc.setColor(0x1C2126, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(innerPart(C, C, _trianglePart));
        }
        clean(dc, 189, 30, 12, 12);
        clean(dc, 253, 30, 12, 12);
        dc.setColor(dotColor(false), Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(195, 36, 4);
        dc.fillCircle(259, 36, 4);
    }

    // x and y are the way from its place, not zero only in always-on.
    private function drawDate(dc as Canvas, x as Number, y as Number, day as String, number as String) as Void {
        y += C + shifts[3];
        var font = dateFont(dc, day + number, _dataFont);
        var left = x + 364 - dc.getTextWidthInPixels(day + number, font) / 2;
        dc.setColor(dataColor(), Graphics.COLOR_TRANSPARENT);
        text(dc, left, y, font, day, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        text(dc, left + dc.getTextWidthInPixels(day, font), y, font, number, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Left edge of a field in the middle of its place.
    private function fieldLeft(index as Number, width as Number) as Number {
        var x = SPOTS[index][0] - width / 2;
        // Five digits at 9 would run into the hour mark.
        return x < 32 ? 32 : x;
    }

    // The icon and the gap next to it.
    private function iconWidth(index as Number) as Number {
        var width = outlineWidth(_fields[index]);
        return _bare[index] || width == 0 ? 0 : width + 8;
    }

    private function fieldWidth(dc as Canvas, index as Number, value as String) as Number {
        return valueWidth(dc, _fields[index], value, _dataFont) + iconWidth(index);
    }

    // Finds the place of a field or the date (3) for this minute. It takes long on a watch and every wake-up asks
    // again, so nothing is done if all it depends on is as before: time, hands and the widths of value and icon.
    private function place(dc as Canvas, index as Number, hourAngle as Decimal, today as Gregorian.Info) as Void {
        var minute = today.min as Number;
        // The heart rate changes within the minute.
        var pulse = index < 3 && _fields[index] == Complications.COMPLICATION_TYPE_HEART_RATE;
        var textWidth = 0;
        var icon = 0;
        if (index < 3) {
            textWidth = valueWidth(dc, _fields[index], pulse ? "000" : _values[index], _dataFont);
            // With its icon, whatever _bare says.
            icon = outlineWidth(_fields[index]);
        }
        // Room for 3 kinds of hands, widths below 500 and icons below 64: less than 2^28.
        var key = (((today.hour as Number * 60 + minute) * 3 + _hands) * 500 + textWidth) * 64 + icon;
        if (key == _placedFor[index]) {
            return;
        }
        _placedFor[index] = key;
        var shift = null as Number?;
        if (index == 3) {
            shift = freeShift(3, 364, 120, hourAngle, minute);
        } else {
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
            // A hand that is on one side of the place from its root to its tip blocks nothing. Most are, and the steps
            // below take long on a watch.
            var root = upright ? C - x : C - y;
            var end = root + tip * (upright ? sin : -cos);
            var clear = across + 6 + hand[3][0];
            if ((root > clear && end > clear) || (root < -clear && end < -clear)) {
                continue;
            }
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
        dc.setColor(alert(_fields[index], dataColor()), Graphics.COLOR_TRANSPARENT);
        x += icon;
        x += drawArrow(dc, x, y, _fields[index]);
        text(dc, x, y, _dataFont, value, Graphics.TEXT_JUSTIFY_LEFT);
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

    // Of one hand, see _turned. drawHand() has cleared it if the hand has moved.
    private function turned(hand as Number, part as Number, points as Array<Array<Number> >, angle as Decimal,
            x as Number, y as Number) as Array<Point2D> {
        var known = _turned[hand][part];
        if (known == null) {
            known = turn(points, angle, x, y);
            _turned[hand][part] = known;
        }
        return known;
    }

    private function outline(dc as Canvas, points as Array<Point2D>, width as Number) as Void {
        dc.setPenWidth(width);
        for (var i = 0; i < points.size(); i++) {
            var next = points[(i + 1) % points.size()];
            dc.drawLine(points[i][0], points[i][1], next[0], next[1]);
        }
    }

    // For everything that is filled on the screen itself: setFill() overrides setColor() for all later fills, and
    // shadows and see-through hands need it. MIP has only see-through hands, and setFill() does not know its colors.
    private function fillColor(dc as Canvas, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (_alpha && (!MIP || _hands == 1)) {
            dc.setFill(0xFF000000 | color);
        }
    }

    // A thin ring in the color of the hands.
    private function drawNightCap(dc as Canvas, x as Number, y as Number) as Void {
        fillColor(dc, Graphics.COLOR_BLACK);
        dc.fillCircle(x, y, 10);
        dc.setColor(glow(LUME), Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawCircle(x, y, 10);
    }

    // A solid hand is steel, lit from above, with luminous paint. A see-through hand is a light frame with a solid
    // root, its blade has 20 % of the frame's color. In always-on a solid hand shows its edge and paint, a
    // see-through one all of it.
    // rafiki: ignore[too-many-arguments] plain values, an object for them would be made at every redraw
    private function drawHand(dc as Canvas, hand as Number, shape as Array<Array<Number> >,
            root as Array<Array<Number> >, lume as Array<Array<Number> >, angle as Decimal, x as Number, y as Number,
            dim as Boolean) as Void {
        // x and y differ by a few pixels at most.
        var center = x * 1000 + y;
        if (angle != _turnedAngle[hand] || center != _turnedCenter[hand]) {
            _turnedAngle[hand] = angle;
            _turnedCenter[hand] = center;
            _turned[hand] = [null, null, null, null] as Array<Array<Point2D>?>;
        }
        var points = turned(hand, 0, shape, angle, x, y);
        var seeThrough = _hands == 1;
        if (!MIP && _alpha && !dim && !seeThrough) {
            // Two steps make the shadow soft.
            dc.setFill(0x60000000);
            dc.fillPolygon(turned(hand, 1, shape, angle, x + 2, y + 5));
            dc.fillPolygon(turned(hand, 2, shape, angle, x + 4, y + 9));
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        outline(dc, points, 7);
        if (dim && !seeThrough) {
            fillColor(dc, Graphics.COLOR_BLACK);
            dc.fillPolygon(points);
            dc.setColor(glow(LUME), Graphics.COLOR_TRANSPARENT);
            outline(dc, points, 2);
            fillColor(dc, glow(LUME));
            dc.fillPolygon(turned(hand, 3, lume, angle, x, y));
            return;
        }
        if (dim || seeThrough) {
            var color = dim ? glow(LUME) : LIGHT;
            fillColor(dc, color);
            if (seeThrough && _alpha) {
                dc.setFill(0x33000000 | color);
            }
            if (!seeThrough || _alpha) {
                dc.fillPolygon(points);
            }
            outline(dc, points, 4);
            if (seeThrough) {
                fillColor(dc, color);
                dc.fillPolygon(turned(hand, 3, root, angle, x, y));
            }
            return;
        }
        // Points 0 and 1 are the left side, 4 and 3 the right one. The light half comes last, so the tip is light.
        var leftIsUp = Math.sin(angle) >= 0;
        dc.setPenWidth(4);
        for (var i = 0; i < 2; i++) {
            var left = leftIsUp == (i == 1);
            var end = points[left ? 0 : 4];
            var shoulder = points[left ? 1 : 3];
            fillColor(dc, i == 1 ? LIGHT : SHADE);
            dc.fillPolygon([end, shoulder, points[2], [x, y] as Point2D] as Array<Point2D>);
            dc.drawLine(end[0], end[1], shoulder[0], shoulder[1]);
            dc.drawLine(shoulder[0], shoulder[1], points[2][0], points[2][1]);
        }
        if (!MIP) {
            var inlay = turned(hand, 3, lume, angle, x, y);
            fillColor(dc, LUME);
            dc.fillPolygon(inlay);
            dc.setColor(0x5F666C, Graphics.COLOR_TRANSPARENT);
            outline(dc, inlay, 1);
        }
    }
}
