import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Coordinates are pixels of a 454 x 454 display, Canvas.mc scales them for the other sizes.
class FaceView extends DataFace {
    private const C = 227;
    // Values in always-on, darker than the time.
    private const DIM = 0x8A8A8A;

    private const MONTHS = [
        "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"
    ] as Array<String>;

    // Steps around a circle of 3 px.
    private const OUTLINE = [
        [3, 0], [2, 2], [0, 3], [-2, 2], [-3, 0], [-2, -2], [0, -3], [2, -2]
    ] as Array<Array<Number> >;

    // Of the top and the bottom arc.
    private const SEGMENTS = [31, 35] as Array<Number>;

    // The edge of the window with the time: the four corners and the ends, which follow the rim. Each an arc with its
    // center, radius, angles and the angle of a piece, which has one color.
    private const EDGE = [
        [429, 175, 16, 14, 90, 19], [25, 175, 16, 90, 166, 19], [C, C, 225, 165, 195, 5],
        [25, 279, 16, 194, 270, 19], [429, 279, 16, 270, 346, 19], [C, C, 225, 345, 375, 5]
    ] as Array<Array<Number> >;

    // Garmin's scalable system fonts, nothing is bundled.
    private var _timeFont as FontType;
    private var _dateFont as FontType;
    private var _smallDateFont as FontType;
    private var _dataFont as FontType;
    private var _aodTimeFont as FontType;
    private var _aodDateFont as FontType;
    private var _aodDataFont as FontType;

    // The dial with the arcs and the time, each redrawn only when it changes.
    private var _back as BufferedBitmap? = null;
    private var _shownArcs as String = "";
    private var _shownTime as String = "";

    // Always-on: 0 filled digits, 1 outlined digits, 2 filled digits with all data.
    private var _alwaysOn as Number = 0;
    private var _seconds as Boolean = true;

    private var _values as Array<String> = ["", "", "", ""] as Array<String>;

    // Lit segments of the top and the bottom arc, -1 for no arc.
    private var _arcs as Array<Number> = [0, 0] as Array<Number>;
    private var _arcValues as Array<String> = ["", ""] as Array<String>;

    // Complication types of the two arcs and the four fields, set in onShow().
    private var _arcTypes as Array<Number> = [0, 0] as Array<Number>;
    private var _fields as Array<Number> = [0, 0, 0, 0] as Array<Number>;

    function initialize() {
        DataFace.initialize();
        _timeFont = font("RobotoCondensedBold", 172);
        _dateFont = font("RobotoCondensedBold", 72);
        _smallDateFont = font("RobotoCondensedBold", 60);
        _dataFont = font("RobotoCondensedBold", 44);
        _aodTimeFont = font("RobotoCondensedRegular", 148);
        _aodDateFont = font("RobotoCondensedRegular", 59);
        _aodDataFont = font("RobotoCondensedRegular", 44);
        try {
            _back = bitmap();
            if (!MIP && dialBack == null) {
                var back = bitmap();
                drawSurface(back.getDc());
                drawWindow(canvas(back.getDc()));
                dialBack = back;
            }
        } catch (e instanceof Lang.Exception) {
            // Works without them.
        }
    }

    function onShow() as Void {
        for (var i = 0; i < 4; i++) {
            _fields[i] = setting(i);
        }
        loadLook();
        _alwaysOn = setting(ALWAYS_ON);
        _seconds = setting(SECONDS) == 1;
        load();
        // Being tried out in the settings.
        if (triedIndex == ALWAYS_ON) {
            onEnterSleep();
        }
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
        loadData();
        for (var i = 0; i < 4; i++) {
            _values[i] = fieldValue(_fields[i]);
        }
        // Here and not in onShow(), so that a low battery goes away after charging.
        _arcTypes = [topArc(), setting(BOTTOM_ARC)] as Array<Number>;
        for (var i = 0; i < 2; i++) {
            if (_arcTypes[i] == EMPTY) {
                _arcs[i] = -1;
            } else {
                var part = percentOf(_arcTypes[i]);
                // Whole segments only, the last one lights up when the goal is reached.
                _arcs[i] = SEGMENTS[i] * (part < 0 ? 0 : (part > 100 ? 100 : part)) / 100;
            }
            // Next to an arc there is room for the exact steps.
            _arcValues[i] = _arcTypes[i] == Complications.COMPLICATION_TYPE_STEPS ? _steps.toString()
                : fieldValue(_arcTypes[i]);
        }
    }

    function onUpdate(screen as Dc) as Void {
        var dc = canvas(screen);
        var now = Time.now();
        var today = Gregorian.info(now, Time.FORMAT_SHORT);
        var day = dayName(today);
        var month = _translated ? capitals(Gregorian.info(now, Time.FORMAT_MEDIUM).month as String, 5)
            : MONTHS[today.month as Number - 1];
        var date = day + today.day + " " + month;
        var hour = hourText(today.hour);
        var minute = today.min.format("%02d");

        dc.setAntiAlias(true);

        if (_asleep && !MIP) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            // Burn-in protection: a loop of 16 places within 4 px of the center, one step a minute.
            var x = (today.min % 16 - 8).abs() - 4;
            var y = ((today.min + 4) % 16 - 8).abs() - 4;
            dc.setColor(0x9C9C9C, Graphics.COLOR_TRANSPARENT);
            text(dc, C + x, 138 + y, _aodDateFont, date, Graphics.TEXT_JUSTIFY_CENTER);
            var middle = C + x + timeShift(dc, _aodTimeFont, hour, minute);
            drawDimTime(dc, middle, 272 + y, ":", Graphics.TEXT_JUSTIFY_CENTER);
            drawDimTime(dc, middle - 18, 272 + y, hour, Graphics.TEXT_JUSTIFY_RIGHT);
            drawDimTime(dc, middle + 18, 272 + y, minute, Graphics.TEXT_JUSTIFY_LEFT);
            _dim = true;
            if (_alwaysOn == 2) {
                load();
                dc.setPenWidth(6);
                drawArc(dc, 0, x, y);
                drawArc(dc, 1, x, y);
                drawData(dc, x, y);
            } else if (_battery < 20) {
                drawIcon(dc, C + x, 330 + y, Complications.COMPLICATION_TYPE_BATTERY as Number);
            }
            _dim = false;
            return;
        }

        if (_asleep) {
            // Visible all day and drawn once a minute, so the data has to keep up.
            load();
        }
        var middle = C + timeShift(dc, _timeFont, hour, minute);
        var back = _back;
        if (back == null) {
            drawArcs(dc);
            drawTime(dc, middle, hour, minute);
        } else {
            var backDc = canvas(back.getDc());
            backDc.setAntiAlias(true);
            var arcs = [_accent, alert(_arcTypes[0], 0), _arcs[0], alert(_arcTypes[1], 0), _arcs[1]].toString();
            if (!arcs.equals(_shownArcs)) {
                _shownArcs = arcs;
                _shownTime = "";
                drawArcs(backDc);
            }
            if (!_shownTime.equals(hour + minute)) {
                _shownTime = hour + minute;
                drawTime(backDc, middle, hour, minute);
            }
            dc.drawBitmap(0, 0, back);
        }

        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        // English dates need up to 330, some languages more.
        var dateFont = dc.getTextWidthInPixels(date, _dateFont) > 335 ? _smallDateFont : _dateFont;
        var left = C - dc.getTextWidthInPixels(date, dateFont) / 2;
        text(dc, left, 138, dateFont, date, Graphics.TEXT_JUSTIFY_LEFT);
        // The day once more in the accent.
        left += dc.getTextWidthInPixels(day, dateFont);
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        text(dc, left, 138, dateFont, today.day.toString(), Graphics.TEXT_JUSTIFY_LEFT);

        if (_seconds && !_asleep) {
            dc.setColor(0xC4C9CF, Graphics.COLOR_TRANSPARENT);
            text(dc, middle + 27 + dc.getTextWidthInPixels(minute, _timeFont), 279, _dataFont,
                today.sec.format("%02d"), Graphics.TEXT_JUSTIFY_LEFT);
        }
        if (_phoneLost) {
            drawPhoneLost(dc, middle - 38 - dc.getTextWidthInPixels(hour, _timeFont), 279);
        }

        for (var i = 0; i < 4; i++) {
            if (_fields[i] == Complications.COMPLICATION_TYPE_HEART_RATE || _fields[i] == UTC) {
                _values[i] = fieldValue(_fields[i]);
            }
        }
        drawData(dc, 0, 0);
    }

    // The time is set into the dial like a display window: its frame is dim at the top and catches the light below.
    private function drawWindow(dc as Canvas) as Void {
        dc.setAntiAlias(true);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(9, 159, 436, 136, 16);
        dc.setClip(0, 175, 454, 104);
        dc.fillCircle(C, C, 225);
        dc.clearClip();
        dc.setPenWidth(3);
        for (var i = 0; i < EDGE.size(); i++) {
            var edge = EDGE[i];
            for (var angle = edge[3]; angle < edge[4]; angle += edge[5]) {
                var y = edge[1] - edge[2] * Math.sin((angle + edge[5] / 2) * Math.PI / 180);
                var part = ((y - 159) * 100 / 136).toNumber();
                dc.setColor(mix(0x484E54, 0xA8B0B7, part * part / 100), Graphics.COLOR_TRANSPARENT);
                dc.drawArc(edge[0], edge[1], edge[2], Graphics.ARC_COUNTER_CLOCKWISE, angle % 360,
                    (angle + edge[5]) % 360);
            }
        }
        dc.setColor(0x484E54, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(25, 159, 429, 159);
        dc.setColor(0xA8B0B7, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(25, 295, 429, 295);
    }

    // The dial with the arcs, the time has to follow.
    private function drawArcs(dc as Canvas) as Void {
        var back = dialBack;
        if (back == null) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            drawWindow(dc);
        } else {
            dc.drawBitmap(0, 0, back);
        }
        dc.setPenWidth(6);
        drawArc(dc, 0, 0, 0);
        drawArc(dc, 1, 0, 0);
    }

    // Part of the time in always-on. The SDK has no outlined text: the outline is the text drawn
    // around its place, with the text itself in black on top.
    private function drawDimTime(dc as Canvas, x as Number, y as Number, value as String,
            justify as TextJustification) as Void {
        dc.setColor(NIGHT, Graphics.COLOR_TRANSPARENT);
        if (_alwaysOn == 1) {
            for (var i = 0; i < OUTLINE.size(); i++) {
                text(dc, x + OUTLINE[i][0], y + OUTLINE[i][1], _aodTimeFont, value, justify);
            }
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        }
        text(dc, x, y, _aodTimeFont, value, justify);
    }

    // y is the baseline.
    private function text(dc as Canvas, x as Number, y as Number, font as FontType, value as String,
            justify as TextJustification) as Void {
        dc.drawText(x, y - toFace(Graphics.getFontAscent(font)), font, value, justify);
    }

    // From the center to the colon, so that the whole time is centered. Zero for two-digit hours.
    private function timeShift(dc as Canvas, font as FontType, hour as String, minute as String) as Number {
        return (dc.getTextWidthInPixels(hour, font) - dc.getTextWidthInPixels(minute, font)) / 2;
    }

    private function drawTime(dc as Canvas, x as Number, hour as String, minute as String) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(47, 165, 360, 124);
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        text(dc, x - 21, 279, _timeFont, hour, Graphics.TEXT_JUSTIFY_RIGHT);
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        text(dc, x + 21, 279, _timeFont, minute, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(0xC4C9CF, Graphics.COLOR_TRANSPARENT);
        text(dc, x, 279, _timeFont, ":", Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Segments of 3 degrees every 4 degrees, drawArc() takes whole degrees only. The accent gets lighter from one to
    // the next, the red of a low battery and the 64 colors of a MIP display do not. In always-on only the lit ones are
    // drawn, in gray. x and y are the way from its place.
    private function drawArc(dc as Canvas, index as Number, x as Number, y as Number) as Void {
        var start = index == 0 ? 149 : 201;
        var step = index == 0 ? -4 : 4;
        var color = alert(_arcTypes[index], _dim ? 0x6A6E72 : _accent);
        var tip = color == _accent && !MIP ? ARC_TIPS[ACCENTS.indexOf(color)] : color;
        for (var i = 0; _arcs[index] >= 0 && i < (_dim ? _arcs[index] : SEGMENTS[index]); i++) {
            dc.setColor(i < _arcs[index] ? mix(color, tip, i * 100 / SEGMENTS[index]) : 0x3C4248,
                Graphics.COLOR_TRANSPARENT);
            dc.drawArc(C + x, C + y, 216, Graphics.ARC_COUNTER_CLOCKWISE, start + i * step, start + i * step + 3);
        }
    }

    // The values of the arcs and the fields. x and y are the way from their places, not zero only in always-on.
    private function drawData(dc as Canvas, x as Number, y as Number) as Void {
        var font = _dim ? _aodDataFont : _dataFont;
        for (var i = 0; i < 2; i++) {
            // The icon says what an arc shows, the value is exact. Icon (32 px), gap (8 px) and value are centered as
            // one.
            var left = x + C - (40 + dc.getTextWidthInPixels(_arcValues[i], font)) / 2;
            var bottom = y + (i == 0 ? 70 : 420);
            drawIcon(dc, left + 16, bottom, _arcTypes[i]);
            dc.setColor(alert(_arcTypes[i], _dim ? DIM : WHITE), Graphics.COLOR_TRANSPARENT);
            text(dc, left + 40, bottom, font, _arcValues[i], Graphics.TEXT_JUSTIFY_LEFT);
        }
        for (var i = 0; i < 4; i++) {
            var left = x + (i % 2 == 0 ? 106 : 246);
            var bottom = y + (i < 2 ? 337 : 378);
            drawIcon(dc, left, bottom, _fields[i]);
            dc.setColor(_dim ? DIM : 0xC4C9CF, Graphics.COLOR_TRANSPARENT);
            text(dc, left + 25, bottom, font, _values[i], Graphics.TEXT_JUSTIFY_LEFT);
        }
    }
}
