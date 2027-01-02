import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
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

    // Of each arc. Those from GAP_FROM to GAP_TO make room for icon and value, LIT are left.
    private const SEGMENTS = 27;
    private const GAP_FROM = 10;
    private const GAP_TO = 16;
    private const LIT = 20;

    // What drawData() draws: everything, all but the number of the heart rate, or only that.
    private const ALL = 0;
    private const KEPT = 1;
    private const PULSE = 2;

    // Garmin's scalable system fonts, nothing is bundled.
    private var _timeFont as FontType;
    private var _dateFont as FontType;
    private var _smallDateFont as FontType;
    private var _labelFont as FontType;
    private var _secondFont as FontType;
    private var _aodTimeFont as FontType;
    private var _aodDateFont as FontType;
    private var _aodLabelFont as FontType;
    // Of the fields by line height, negative in always-on. Made when first needed, see rowFont().
    private var _fieldFonts as Dictionary<Number, FontType> = {} as Dictionary<Number, FontType>;

    // The dial with arcs, icons and values, and the time, each redrawn only when it changes. The heart rate is not in
    // it: it changes all the time.
    private var _back as BufferedBitmap? = null;
    private var _shownArcs as String = "";
    private var _shownTime as String = "";
    private var _prepared as Boolean = false;

    // Always-on: 0 time and date, 2 with all data.
    private var _alwaysOn as Number = 0;
    private var _seconds as Boolean = true;
    private var _smallBattery as Boolean = true;
    // Whether unread notifications show an amber bell above the seconds, and whether there are any.
    private var _notifyBell as Boolean = false;
    private var _unread as Boolean = false;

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
        _labelFont = font("RobotoCondensedBold", 41);
        _secondFont = font("RobotoCondensedBold", 38);
        // As large as awake but thin, for less light.
        _aodTimeFont = font("RobotoCondensedRegular", 172);
        _aodDateFont = font("RobotoCondensedRegular", 59);
        _aodLabelFont = font("RobotoCondensedRegular", 41);
    }

    // The picture, on the first redraw. It stays while the face is hidden, see free().
    private function prepare() as Void {
        try {
            _back = bitmap();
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
        _smallBattery = setting(BATTERY) == 1;
        _notifyBell = setting(NOTIFY_BELL) == 1;
        load();
        // Being tried out in the settings.
        if (triedIndex == ALWAYS_ON || triedIndex == BRIGHTNESS) {
            onEnterSleep();
        }
    }

    // The picture stays, coming back draws only what has changed.
    function onHide() as Void {
        // Without memory for it, the next redraw tries again.
        if (_back == null) {
            free();
        }
    }

    // The face's own picture. The preview frees it when it closes: it is a second face.
    function free() as Void {
        _back = null;
        _shownArcs = "";
        _shownTime = "";
        _prepared = false;
    }

    function onExitSleep() as Void {
        _asleep = false;
        load();
    }

    function onEnterSleep() as Void {
        _asleep = true;
        WatchUi.requestUpdate();
    }

    // Read once a minute in Time & Date always-on so a low battery or new notification still shows.
    protected function loadBattery() as Void {
        _battery = System.getSystemStats().battery.toNumber();
        _unread = hasUnread();
    }

    // Only read when the setting is on.
    private function hasUnread() as Boolean {
        if (!_notifyBell) {
            return false;
        }
        var count = read(Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT);
        return count instanceof Number && count > 0;
    }

    private function load() as Void {
        loadData();
        _unread = hasUnread();
        for (var i = 0; i < 4; i++) {
            _values[i] = fieldValue(_fields[i]);
        }
        // Here and not in onShow(), so that a low battery goes away after charging.
        _arcTypes = [topArcFor(_battery), setting(BOTTOM_ARC)] as Array<Number>;
        for (var i = 0; i < 2; i++) {
            if (_arcTypes[i] == EMPTY) {
                _arcs[i] = -1;
            } else {
                var part = percentOf(_arcTypes[i]);
                // Whole segments only, the last one lights up when the goal is reached.
                _arcs[i] = LIT * (part < 0 ? 0 : (part > 100 ? 100 : part)) / 100;
            }
            _arcValues[i] = fieldValue(_arcTypes[i]);
        }
    }

    function onUpdate(screen as Dc) as Void {
        followScreen();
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
            // Darker than the time, which comes first.
            dc.setColor(_bright ? 0x9C9C9C : 0x7C7C7C, Graphics.COLOR_TRANSPARENT);
            text(dc, C + x, 138 + y, _aodDateFont, date, Graphics.TEXT_JUSTIFY_CENTER);
            var middle = C + x + timeShift(dc, _aodTimeFont, hour, minute);
            // Size and place as awake, so that nothing jumps.
            drawDimTime(dc, middle, 279 + y, ":", 0xC4C9CF, Graphics.TEXT_JUSTIFY_CENTER);
            drawDimTime(dc, middle - 21, 279 + y, hour, WHITE, Graphics.TEXT_JUSTIFY_RIGHT);
            drawDimTime(dc, middle + 21, 279 + y, minute, _accent, Graphics.TEXT_JUSTIFY_LEFT);
            _dim = true;
            if (_alwaysOn == 2) {
                load();
                dc.setPenWidth(6);
                drawArc(dc, 0, x, y);
                drawArc(dc, 1, x, y);
                drawData(dc, x, y, ALL);
            } else {
                loadBattery();
                if (!_smallBattery && _battery < 20) {
                    drawIcon(dc, C + x, 330 + y, Complications.COMPLICATION_TYPE_BATTERY as Number);
                }
            }
            // With time and date only a low battery is worth the light.
            if (_smallBattery && (_alwaysOn == 2 || _battery < 20)) {
                drawBattery(dc, x, y);
            }
            if (_unread) {
                drawNotifyBell(dc, middle + 195, 240 + y, true);
            }
            _dim = false;
            return;
        }

        if (_asleep) {
            // Visible all day and drawn once a minute, so the data has to keep up.
            load();
        }
        var middle = C + timeShift(dc, _timeFont, hour, minute);
        if (!_prepared) {
            _prepared = true;
            prepare();
        }
        for (var i = 0; i < 4; i++) {
            if (_fields[i] == Complications.COMPLICATION_TYPE_HEART_RATE || _fields[i] == ZONE_TIME) {
                _values[i] = fieldValue(_fields[i]);
            }
        }
        var back = _back;
        if (back == null) {
            drawArcs(dc);
            drawTime(dc, middle, hour, minute);
        } else {
            var arcs = keptData();
            var time = hour + minute;
            // getDc() alone takes 9 ms on a watch.
            if (!arcs.equals(_shownArcs) || !time.equals(_shownTime)) {
                var backDc = canvas(back.getDc());
                backDc.setAntiAlias(true);
                if (!arcs.equals(_shownArcs)) {
                    _shownArcs = arcs;
                    drawArcs(backDc);
                    drawData(backDc, 0, 0, KEPT);
                }
                _shownTime = time;
                drawTime(backDc, middle, hour, minute);
            }
            dc.drawBitmap(0, 0, back);
        }

        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        // English dates need up to 330, some languages more.
        var dateFont = dc.getTextWidthInPixels(date, _dateFont) > 335 ? _smallDateFont : _dateFont;
        var left = C - dc.getTextWidthInPixels(date, dateFont) / 2;
        text(dc, left, 132, dateFont, date, Graphics.TEXT_JUSTIFY_LEFT);
        // The day once more in the accent.
        left += dc.getTextWidthInPixels(day, dateFont);
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        text(dc, left, 132, dateFont, today.day.toString(), Graphics.TEXT_JUSTIFY_LEFT);

        if (_seconds && !_asleep) {
            dc.setColor(0xC4C9CF, Graphics.COLOR_TRANSPARENT);
            text(dc, middle + 21 + dc.getTextWidthInPixels(minute, _timeFont), 279, _secondFont,
                today.sec.format("%02d"), Graphics.TEXT_JUSTIFY_LEFT);
        }
        if (_phoneLost) {
            // Above the seconds.
            drawPhoneLost(dc, middle + 195, 240);
        }
        if (_unread) {
            drawNotifyBell(dc, middle + (_phoneLost ? 190 : 195), _phoneLost ? 206 : 240, false);
        }

        drawData(dc, 0, 0, back == null ? ALL : PULSE);
    }

    // Always amber, dimmed in always-on unless Bright.
    protected function drawNotifyBell(dc as Canvas, x as Number, y as Number, aod as Boolean) as Void {
        _ink = aod && !_bright ? mix(AMBER, 0x000000, 30) : AMBER;
        drawIcon(dc, x, y, Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT as Number);
        _ink = null;
    }

    // All that the arcs, icons and values in the kept picture depend on. Of the heart rate only its length, which moves
    // the icon of a field alone in its row.
    private function keptData() as String {
        var values = [] as Array<String>;
        for (var i = 0; i < 4; i++) {
            values.add(_fields[i] == Complications.COMPLICATION_TYPE_HEART_RATE ? _values[i].length().toString()
                : _values[i]);
        }
        return [_accent, _colored, _battery < 20, _smallBattery ? batteryCells() : 0, _condition, _sunRises,
            _windBearing].toString() + _arcTypes + _arcs + _arcValues + _fields + values;
    }

    // The dial with the arcs, the time has to follow.
    private function drawArcs(dc as Canvas) as Void {
        drawSurface(dc);
        dc.setPenWidth(6);
        drawArc(dc, 0, 0, 0);
        drawArc(dc, 1, 0, 0);
        if (_smallBattery) {
            drawBattery(dc, 0, 0);
        }
    }

    // Of five, rounded, at least one.
    private function batteryCells() as Number {
        return _battery < 20 ? 1 : (_battery + 10) / 20;
    }

    // The watch's battery at 9 o'clock: five cells in a curved outline with a cap on top. x and y are the way from its
    // place.
    protected function drawBattery(dc as Canvas, x as Number, y as Number) as Void {
        x += C;
        y += C;
        dc.setColor(shade(0x3A4147), Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawArc(x, y, 219, Graphics.ARC_COUNTER_CLOCKWISE, 170, 191);
        dc.drawArc(x, y, 205, Graphics.ARC_COUNTER_CLOCKWISE, 170, 191);
        // The ends, with cut corners: angle of the corners, angle of the end.
        var ends = [[170, 169], [191, 192]] as Array<Array<Number> >;
        for (var i = 0; i < 2; i++) {
            var corners = [[219, ends[i][0]], [216, ends[i][1]], [208, ends[i][1]], [205, ends[i][0]]]
                as Array<Array<Number> >;
            for (var j = 0; j < 3; j++) {
                var from = corners[j][1] * Math.PI / 180;
                var to = corners[j + 1][1] * Math.PI / 180;
                dc.drawLine(x + corners[j][0] * Math.cos(from), y - corners[j][0] * Math.sin(from),
                    x + corners[j + 1][0] * Math.cos(to), y - corners[j + 1][0] * Math.sin(to));
            }
        }
        dc.setPenWidth(6);
        dc.drawArc(x, y, 212, Graphics.ARC_COUNTER_CLOCKWISE, 167, 169);

        // From the bottom. The accent stands back a little, a low battery does not.
        var lit = alert(Complications.COMPLICATION_TYPE_BATTERY as Number,
            _dim ? 0x6A6E72 : (MIP ? _accent : mix(_accent, DIAL, 20)));
        var cells = batteryCells();
        dc.setPenWidth(7);
        for (var i = 0; i < (_dim || MIP ? cells : 5); i++) {
            dc.setColor(i < cells ? lit : 0x22272B, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(x, y, 212, Graphics.ARC_COUNTER_CLOCKWISE, 187 - 4 * i, 190 - 4 * i);
        }
    }

    // Part of the time in always-on. Not at full brightness, because of the burn-in limit.
    private function drawDimTime(dc as Canvas, x as Number, y as Number, value as String,
            color as Number, justify as TextJustification) as Void {
        dc.setColor(mix(color, 0x000000, _bright ? 10 : 34), Graphics.COLOR_TRANSPARENT);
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
        // Only the dial below the time, the arcs stay.
        dc.setClip(47, 150, 360, 145);
        dc.setColor(DIAL, DIAL);
        dc.clear();
        dc.clearClip();
        dc.setColor(WHITE, Graphics.COLOR_TRANSPARENT);
        text(dc, x - 21, 279, _timeFont, hour, Graphics.TEXT_JUSTIFY_RIGHT);
        dc.setColor(_accent, Graphics.COLOR_TRANSPARENT);
        text(dc, x + 21, 279, _timeFont, minute, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(0xC4C9CF, Graphics.COLOR_TRANSPARENT);
        text(dc, x, 279, _timeFont, ":", Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Segments of 4 degrees every 5 degrees, from 23 to 157: drawArc() takes whole degrees only, and this way both
    // sides and both arcs are the same. The accent gets lighter from one to the next, the red of a low battery and the
    // 64 colors of a MIP display do not. In always-on only the lit ones are drawn, in gray. x and y are the way from
    // its place.
    private function drawArc(dc as Canvas, index as Number, x as Number, y as Number) as Void {
        var start = index == 0 ? 153 : 203;
        var step = index == 0 ? -5 : 5;
        var color = alert(_arcTypes[index], _dim ? 0x6A6E72 : _accent);
        var tip = color == _accent && !MIP ? ARC_TIPS[ACCENTS.indexOf(color)] : color;
        for (var i = 0; _arcs[index] >= 0 && i < SEGMENTS; i++) {
            // Counted without the gap.
            var lit = (i < GAP_FROM ? i : i - (GAP_TO - GAP_FROM + 1)) < _arcs[index];
            if (i >= GAP_FROM && i <= GAP_TO || _dim && !lit) {
                continue;
            }
            dc.setColor(lit ? mix(color, tip, i * 100 / SEGMENTS) : 0x3C4248, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(C + x, C + y, 216, Graphics.ARC_COUNTER_CLOCKWISE, start + i * step, start + i * step + 4);
        }
    }

    // The values of the arcs and the fields, part is ALL, KEPT or PULSE. x and y are the way from their places, not zero
    // only in always-on.
    private function drawData(dc as Canvas, x as Number, y as Number, part as Number) as Void {
        for (var i = 0; i < 2 && part != PULSE; i++) {
            drawLabel(dc, i, x, y);
        }
        var places = fieldPlaces(_fields);
        var pulse = Complications.COMPLICATION_TYPE_HEART_RATE as Number;
        for (var row = 0; row < 4; row += 2) {
            if (part == PULSE && _fields[row] != pulse && _fields[row + 1] != pulse) {
                continue;
            }
            var left = places[row];
            var right = places[row + 1];
            var size = _dim ? 44 : 48;
            if (left != null && right != null) {
                // The values start 27 px from the middle of their icons.
                size = rowSize(dc, [_fields[row], _fields[row + 1]] as Array<Number>,
                    [_values[row], _values[row + 1]] as Array<String>, right[0] - left[0] - 54);
            }
            for (var i = row; i < row + 2; i++) {
                var place = places[i];
                if (place != null && (part != PULSE || _fields[i] == pulse)) {
                    drawField(dc, i, x + place[0], y + place[1], place[0] == C, size, part);
                }
            }
        }
    }

    // Icon and value in the gap of an arc, centered as one. The icon has the accent, whatever the other icons have.
    private function drawLabel(dc as Canvas, index as Number, x as Number, y as Number) as Void {
        var type = _arcTypes[index];
        if (type == EMPTY) {
            return;
        }
        var font = _dim ? _aodLabelFont : _labelFont;
        var icon = outlineWidth(type);
        var left = x + C - (icon + 9 + dc.getTextWidthInPixels(_arcValues[index], font)) / 2;
        var bottom = y + (index == 0 ? 43 : 437);
        _ink = _dim ? null : _accent;
        drawIcon(dc, left + icon / 2, bottom, type);
        _ink = null;
        dc.setColor(alert(type, _dim ? DIM : WHITE), Graphics.COLOR_TRANSPARENT);
        text(dc, left + icon + 9, bottom, font, _arcValues[index], Graphics.TEXT_JUSTIFY_LEFT);
    }

    // x is the middle of the icon, or of icon and value if the field is alone in its row.
    private function drawField(dc as Canvas, index as Number, x as Number, y as Number, alone as Boolean,
            size as Number, part as Number) as Void {
        var type = _fields[index];
        var value = _values[index];
        var font = rowFont(size);
        var left = x + 27;
        if (alone) {
            var half = outlineWidth(type) / 2;
            x += half - (half + 27 + valueWidth(dc, type, value, font)) / 2;
            left = x + 27;
        } else if (index % 2 == 1) {
            // The right column is mirrored, the icons are on the outside.
            left = x - 27 - valueWidth(dc, type, value, font);
        }
        if (part != PULSE) {
            drawIcon(dc, x, y, type);
        }
        if (part == KEPT && type == Complications.COMPLICATION_TYPE_HEART_RATE) {
            return;
        }
        dc.setColor(_dim ? DIM : 0xDFE3E6, Graphics.COLOR_TRANSPARENT);
        // The middle of the digits.
        left += drawArrow(dc, left, y - size * 3 / 10, type);
        text(dc, left, y, font, value, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // The largest line height at which the two values of a row keep 18 px between them. The heart rate counts with
    // three digits, so that the size does not jump.
    function rowSize(dc as Canvas, types as Array<Number>, values as Array<String>, room as Number) as Number {
        var size = _dim ? 44 : 48;
        // Only small displays need the last one: their letters are rounded to whole pixels and wider.
        while (size > 24) {
            var font = rowFont(size);
            var width = 0;
            for (var i = 0; i < 2; i++) {
                var value = types[i] == Complications.COMPLICATION_TYPE_HEART_RATE ? "000" : values[i];
                width += valueWidth(dc, types[i], value, font);
            }
            if (width <= room - 18) {
                break;
            }
            size -= 4;
        }
        return size;
    }

    private function rowFont(size as Number) as FontType {
        var key = _dim ? -size : size;
        var known = _fieldFonts[key];
        if (known == null) {
            known = font(_dim ? "RobotoCondensedRegular" : "RobotoCondensedBold", size);
            _fieldFonts[key] = known;
        }
        return known;
    }
}
