import Toybox.Application;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;
import Toybox.WatchUi;

// Only in test builds. Press and hold: the middle of everything on the face finds what is drawn there.
(:test)
function pressFindsTheField(logger as Logger) as Boolean {
    var delegate = new FaceDelegate();
    var date = Complications.COMPLICATION_TYPE_CALENDAR_EVENTS as Number;
    // x, y, expected.
    var points = [
        [227, 40, topArc()], [227, 60, topArc()], [227, 61, date], [227, 115, date], [100, 120, date],
        [104, 330, setting(0)], [350, 330, setting(1)], [122, 380, setting(2)], [332, 380, setting(3)],
        [227, 420, setting(BOTTOM_ARC)], [227, 210, EMPTY],
        // The upper fields reach into the time, a finger is wider than they are high.
        [106, 240, setting(0)], [300, 240, setting(1)]
    ] as Array<Array<Number> >;
    for (var i = 0; i < points.size(); i++) {
        var point = points[i];
        Test.assertEqualMessage(delegate.typeAt(point[0], point[1]), point[2], point.toString());
    }
    return true;
}

// With 3, 2, 1 or no fields the ones that are there take the room.
(:test)
function fewerFieldsMoveUp(logger as Logger) as Boolean {
    var w = Complications.COMPLICATION_TYPE_CURRENT_WEATHER as Number;
    var none = EMPTY;
    // Types, then x, y and the expected field for each point.
    var cases = [
        // 3: the third is alone in the lower row.
        [[w, w, w, none], [100, 330, 0], [350, 330, 1], [100, 380, 2], [350, 380, 2], [227, 353, 1], [227, 354, 2]],
        [[none, w, w, w], [100, 330, 1], [350, 330, 1], [100, 380, 2], [350, 380, 3]],
        // 2 in one row, which sits between both: any height.
        [[w, w, none, none], [100, 240, 0], [100, 399, 0], [350, 240, 1], [350, 399, 1]],
        [[none, none, w, w], [100, 240, 2], [350, 399, 3]],
        // 2 in two rows.
        [[w, none, none, w], [350, 330, 0], [100, 380, 3]],
        // 1 and none.
        [[none, none, none, w], [100, 240, 3], [350, 399, 3]],
        [[none, none, none, none], [227, 300, -1]]
    ] as Array<Array<Array<Number> > >;
    for (var i = 0; i < cases.size(); i++) {
        var types = cases[i][0];
        for (var j = 1; j < cases[i].size(); j++) {
            var point = cases[i][j];
            Test.assertEqualMessage(fieldAt(types, point[0], point[1]), point[2], types + " " + point);
        }
    }
    // The middle of the icon and the baseline.
    var places = fieldPlaces([w, w, w, none] as Array<Number>);
    Test.assertEqual((places[0] as Array<Number>).toString(), "[104, 344]");
    Test.assertEqual((places[1] as Array<Number>).toString(), "[350, 344]");
    Test.assertEqual((places[2] as Array<Number>).toString(), "[227, 393]");
    Test.assert(places[3] == null);
    places = fieldPlaces([none, none, w, w] as Array<Number>);
    Test.assertEqual((places[2] as Array<Number>).toString(), "[104, 360]");
    Test.assertEqual((places[3] as Array<Number>).toString(), "[350, 360]");
    places = fieldPlaces([none, w, none, none] as Array<Number>);
    Test.assertEqual((places[1] as Array<Number>).toString(), "[227, 360]");
    return true;
}

// The widest values keep their distance in both rows, whichever side they are on.
(:test)
function widestValuesFit(logger as Logger) as Boolean {
    var screen = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)})
        .get() as BufferedBitmap;
    var dc = canvas(screen.getDc());
    var face = new FaceView();
    var wide = ["-10/-18°", "102/84°"] as Array<String>;
    var others = ["16:16", "12.8k", "100%", "1284", "-18°"] as Array<String>;
    var types = [HIGH_LOW, HIGH_LOW] as Array<Number>;
    var rooms = [192, 156] as Array<Number>;
    for (var r = 0; r < 2; r++) {
        for (var i = 0; i < wide.size(); i++) {
            for (var j = 0; j < others.size(); j++) {
                var size = face.rowSize(dc, types, [wide[i], others[j]] as Array<String>, rooms[r]);
                var font = font("RobotoCondensedBold", size);
                var one = dc.getTextWidthInPixels(wide[i], font);
                var two = dc.getTextWidthInPixels(others[j], font);
                logger.debug(rooms[r] + " " + wide[i] + " " + others[j] + ": " + size + ", " + one + " + " + two);
                Test.assertMessage(rooms[r] - one - two >= 18, wide[i] + " " + others[j] + " in " + rooms[r]);
            }
        }
    }
    // An everyday pair, a size smaller.
    if (!MIP && toScreen(454) == 454) {
        Test.assertEqual(face.rowSize(dc, types, ["14/6°", "16:16"] as Array<String>, 192), 44);
    }
    return true;
}

(:test)
class BatteryAodFace extends FaceView {
    var battery as Number = 80;
    var batteryDraws as Number = 0;
    var iconDraws as Number = 0;

    function initialize() {
        FaceView.initialize();
    }

    protected function loadData() as Void {
        FaceView.loadData();
        _battery = battery;
    }

    protected function loadBattery() as Void {
        _battery = battery;
    }

    protected function drawBattery(dc as Canvas, x as Number, y as Number) as Void {
        batteryDraws++;
        FaceView.drawBattery(dc, x, y);
    }

    protected function drawIcon(dc as Canvas, x as Number, y as Number, type as Number) as Void {
        if (type == Complications.COMPLICATION_TYPE_BATTERY) {
            iconDraws++;
        }
        FaceView.drawIcon(dc, x, y, type);
    }
}

// Time & Date always-on must re-read the battery so a drop below 20 % overnight still warns.
(:test)
function aodRefreshesBattery(logger as Logger) as Boolean {
    if (MIP) {
        return true;
    }
    var screen = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)})
        .get() as BufferedBitmap;
    var face = new BatteryAodFace();
    try {
        face.battery = 80;
        face.onShow();
        face.onUpdate(screen.getDc());
        face.onEnterSleep();
        face.batteryDraws = 0;
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.batteryDraws, 0, "80 % hidden in Time & Date AOD");

        face.battery = 15;
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.batteryDraws, 1, "15 % warns in Time & Date AOD");

        // With the small battery off, the battery icon below the time warns instead.
        triedIndex = BATTERY;
        triedValue = 0;
        face.battery = 80;
        face.onShow();
        face.onEnterSleep();
        face.iconDraws = 0;
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.iconDraws, 0, "80 % icon hidden in AOD");

        face.battery = 15;
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.iconDraws, 1, "15 % icon warns in AOD");
    } finally {
        triedIndex = -1;
        face.onHide();
        face.free();
    }
    return true;
}

// A low battery takes over the top arc only when nothing else shows the battery.
(:test)
function lowBatteryTakesTopArc(logger as Logger) as Boolean {
    var battery = Complications.COMPLICATION_TYPE_BATTERY as Number;
    var def = setting(TOP_ARC);
    try {
        Test.assertEqualMessage(topArcFor(80), def, "normal battery");
        Test.assertEqualMessage(topArcFor(15), def, "small battery on");

        Application.Storage.setValue(BATTERY, 0);
        Test.assertEqualMessage(topArcFor(15), battery, "takes top arc when small battery is off");

        Application.Storage.setValue(BOTTOM_ARC, battery);
        Test.assertEqualMessage(topArcFor(15), def, "bottom arc already shows battery");
        Application.Storage.deleteValue(BOTTOM_ARC);

        Application.Storage.setValue(2, battery);
        Test.assertEqualMessage(topArcFor(15), def, "a field already shows battery");
        Application.Storage.setValue(2, BATTERY_DAYS);
        Test.assertEqualMessage(topArcFor(15), def, "a field already shows battery days");
    } finally {
        Application.Storage.deleteValue(BATTERY);
        Application.Storage.deleteValue(BOTTOM_ARC);
        Application.Storage.deleteValue(2);
    }
    return true;
}

(:test)
class NotifyBellFace extends FaceView {
    var notifications as Complications.Value? = 0;
    var phoneLost as Boolean = false;
    var reads as Number = 0;
    var bellDraws as Number = 0;
    var bellY as Number = 0;
    var bellInk as Number = 0;

    function initialize() {
        FaceView.initialize();
    }

    protected function read(type as Number) as Complications.Value? {
        if (type == Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT) {
            reads++;
            return notifications;
        }
        return FaceView.read(type);
    }

    protected function loadData() as Void {
        FaceView.loadData();
        _phoneLost = phoneLost;
    }

    protected function drawNotifyBell(dc as Canvas, x as Number, y as Number, aod as Boolean) as Void {
        bellDraws++;
        bellY = y;
        FaceView.drawNotifyBell(dc, x, y, aod);
    }

    protected function drawIcon(dc as Canvas, x as Number, y as Number, type as Number) as Void {
        if (type == Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT) {
            var ink = _ink;
            bellInk = ink == null ? -1 : ink;
        }
        FaceView.drawIcon(dc, x, y, type);
    }
}

(:test)
function notificationBellFollowsRules(logger as Logger) as Boolean {
    var data = dataMenu();
    var toggle = data.getItem(7);
    Test.assert(toggle instanceof WatchUi.ToggleMenuItem);
    Test.assertEqual((toggle as MenuItem).getId() as Number, NOTIFY_BELL);

    var screen = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)})
        .get() as BufferedBitmap;
    var amber = 0xFFB020;
    var dimAmber = mix(amber, 0x000000, 30);
    var face = new NotifyBellFace();
    try {
        // Off (default): nothing is read and no bell is drawn.
        face.notifications = 3;
        face.onShow();
        face.onUpdate(screen.getDc());
        face.onEnterSleep();
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.reads, 0, "off reads nothing");
        Test.assertEqualMessage(face.bellDraws, 0, "off draws no bell");

        Application.Storage.setValue(NOTIFY_BELL, 1);

        // On, awake: amber bell above seconds.
        face.onExitSleep();
        face.onShow();
        face.bellDraws = 0;
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.bellDraws, 1, "unread draws awake");
        Test.assertEqualMessage(face.bellInk, amber, "unread awake amber");
        Test.assertEqualMessage(face.bellY, 240, "above seconds");

        // Still amber even with gray icons, and stacked above crossed-out phone when disconnected.
        Application.Storage.setValue(ICONS, 0);
        face.phoneLost = true;
        face.onShow();
        face.bellDraws = 0;
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.bellDraws, 1, "draws with phone lost");
        Test.assertEqualMessage(face.bellInk, amber, "stays amber with gray icons");
        Test.assertEqualMessage(face.bellY, 206, "stacks above phone lost");
        face.phoneLost = false;
        Application.Storage.deleteValue(ICONS);

        if (!MIP) {
            // Time & Date AOD: dimmed amber in Normal, full amber in Bright, refreshes while asleep.
            face.onShow();
            face.onEnterSleep();
            face.bellDraws = 0;
            face.onUpdate(screen.getDc());
            Test.assertEqualMessage(face.bellDraws, 1, "draws in Time & Date AOD");
            Test.assertEqualMessage(face.bellInk, dimAmber, "dimmed amber in Normal AOD");

            face.notifications = 0;
            face.bellDraws = 0;
            face.onUpdate(screen.getDc());
            Test.assertEqualMessage(face.bellDraws, 0, "clears in AOD when count hits 0");

            face.notifications = 2;
            face.bellDraws = 0;
            face.onUpdate(screen.getDc());
            Test.assertEqualMessage(face.bellDraws, 1, "appears in AOD when unread arrives");

            triedIndex = BRIGHTNESS;
            triedValue = 1;
            face.onShow();
            face.bellDraws = 0;
            face.onUpdate(screen.getDc());
            Test.assertEqualMessage(face.bellDraws, 1, "draws in Bright AOD");
            Test.assertEqualMessage(face.bellInk, amber, "full amber in Bright AOD");

            triedIndex = ALWAYS_ON;
            triedValue = 2;
            face.onShow();
            face.bellDraws = 0;
            face.onUpdate(screen.getDc());
            Test.assertEqualMessage(face.bellDraws, 1, "draws in All-data AOD");
            triedIndex = -1;
            face.onExitSleep();
        }

        // None, null and odd counts: no bell drawn.
        var none = [0, null, -2, -12.5] as Array<Complications.Value?>;
        for (var i = 0; i < none.size(); i++) {
            face.notifications = none[i];
            face.onShow();
            face.bellDraws = 0;
            face.onUpdate(screen.getDc());
            Test.assertEqualMessage(face.bellDraws, 0, "no bell for " + none[i]);
        }
    } finally {
        triedIndex = -1;
        Application.Storage.deleteValue(NOTIFY_BELL);
        Application.Storage.deleteValue(ICONS);
        face.onHide();
        face.free();
    }
    return true;
}
