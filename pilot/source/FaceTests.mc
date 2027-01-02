import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;
import Toybox.WatchUi;

// Only in test builds. Press and hold: the middle of everything on the face finds what is drawn there, also after it
// has moved out of the way of the hands.
(:test)
function pressFindsTheField(logger as Logger) as Boolean {
    var delegate = new FaceDelegate();
    var date = Complications.COMPLICATION_TYPE_CALENDAR_EVENTS as Number;
    for (var move = -40; move <= 40; move += 40) {
        shifts = [move, move, move, move] as Array<Number>;
        // x, y, expected.
        var points = [
            [227 + move, 125, shownField(0)], [90, 227 + move, shownField(1)], [227 + move, 329, shownField(2)],
            [364, 227 + move, date], [227, 40, setting(TRIANGLE)], [150, 227, EMPTY], [310, 100, EMPTY]
        ] as Array<Array<Number> >;
        for (var i = 0; i < points.size(); i++) {
            var point = points[i];
            Test.assertEqualMessage(delegate.typeAt(point[0], point[1]), point[2], move + " " + point);
        }
    }
    return true;
}

(:test)
function zoneMarkFollowsTheHourHand(logger as Logger) as Boolean {
    // Seconds since 00:00 UTC on 1970-01-01, expected mark: 00:00, 09:08, 21:08, 11:59, 12:00.
    var times = [[0, 0], [32880, 45], [76080, 45], [43140, 59], [43200, 0]] as Array<Array<Number> >;
    for (var i = 0; i < times.size(); i++) {
        Test.assertEqual(zoneMark(times[i][0]), times[i][1]);
    }
    return true;
}

// A face whose notifications and battery are set by the test, recording every triangle redraw.
(:test)
class NotifyFace extends FaceView {
    var notifications as Complications.Value? = 0;
    var battery as Number = 80;
    var reads as Number = 0;
    var draws as Number = 0;
    var drawn as Number = -1;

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
        _activity = new ActivityMonitor.Info();
        _battery = battery;
        _steps = 0;
        _phoneLost = false;
        _nextSun = null;
    }

    protected function loadTriangle() as Void {
        FaceView.loadTriangle();
        _battery = battery;
    }

    protected function drawTriangle(dc as Canvas) as Void {
        draws++;
        drawn = triangleColor(false);
        FaceView.drawTriangle(dc);
    }

    function colorOf(handsOnly as Boolean) as Number {
        return triangleColor(handsOnly);
    }

    function dots(handsOnly as Boolean) as Number {
        return dotColor(handsOnly);
    }

    function nightLoad() as Void {
        loadTriangle();
    }
}

(:test)
function notificationColorFollowsRules(logger as Logger) as Boolean {
    var data = dataMenu();
    Test.assertEqual((data.getItem(0) as MenuItem).getId() as Number, TRIANGLE);
    var toggle = data.getItem(1);
    Test.assert(toggle instanceof WatchUi.ToggleMenuItem);
    Test.assertEqual((toggle as MenuItem).getId() as Number, NOTIFY_COLOR);

    var screen = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)})
        .get() as BufferedBitmap;
    var normal = MIP ? 0xEEF1F3 : 0xE4F3D3;
    var amber = 0xFFB020;
    var dimAmber = mix(amber, 0x000000, 30);
    var face = new NotifyFace();
    try {
        // Off (default): nothing is read and the color stays normal.
        face.notifications = 3;
        face.onShow();
        face.onUpdate(screen.getDc());
        face.nightLoad();
        Test.assertEqualMessage(face.reads, 0, "off reads nothing");
        Test.assertEqualMessage(face.drawn, normal, "off awake");
        Test.assertEqualMessage(face.colorOf(true), 0x46945E, "off hands-only");

        Application.Storage.setValue(NOTIFY_COLOR, 1);

        // Unread: amber awake, dimmed in hands-only normal, full amber in Bright and whole dial.
        face.onShow();
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.drawn, amber, "unread awake");
        face.nightLoad();
        Test.assertEqualMessage(face.colorOf(true), dimAmber, "unread hands-only normal");

        triedIndex = BRIGHTNESS;
        triedValue = 1;
        face.onShow();
        face.nightLoad();
        Test.assertEqualMessage(face.colorOf(true), amber, "unread hands-only bright");

        if (!MIP) {
            triedIndex = ALWAYS_ON;
            triedValue = 1;
            face.onShow();
            face.onUpdate(screen.getDc());
            Test.assertEqualMessage(face.drawn, amber, "whole dial uses undimmed amber for tint");
        }
        triedIndex = -1;
        face.onExitSleep();

        // None, null and odd counts: back to normal.
        var none = [0, null, -2, -12.5] as Array<Complications.Value?>;
        for (var i = 0; i < none.size(); i++) {
            face.notifications = none[i];
            face.onShow();
            face.onUpdate(screen.getDc());
            Test.assertEqualMessage(face.drawn, normal, "none awake " + none[i]);
            face.nightLoad();
            Test.assertEqualMessage(face.colorOf(true), 0x46945E, "none hands-only " + none[i]);
        }

        // Low battery: red wins where the triangle is red today.
        face.notifications = 3;
        face.battery = 15;
        face.onShow();
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.drawn, 0xFF5A5F, "low battery red wins awake");
        face.nightLoad();
        Test.assertEqualMessage(face.colorOf(true), 0xB23F42, "low battery red wins always-on");
        Test.assertEqualMessage(face.dots(false), amber, "dots stay amber awake");
        Test.assertEqualMessage(face.dots(true), dimAmber, "dots stay amber always-on");

        // With "None" in the triangle: amber awake (full), still red in hands-only always-on on low battery.
        triedIndex = TRIANGLE;
        triedValue = EMPTY;
        face.onShow();
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.drawn, amber, "empty triangle amber awake");
        face.nightLoad();
        Test.assertEqualMessage(face.colorOf(true), 0xB23F42, "empty triangle red on low battery in always-on");
        face.battery = 80;
        face.nightLoad();
        Test.assertEqualMessage(face.colorOf(true), dimAmber, "empty triangle amber in always-on");
    } finally {
        triedIndex = -1;
        Application.Storage.deleteValue(NOTIFY_COLOR);
        face.onHide();
        face.free();
    }
    return true;
}

// The color must be in _shownTriangle so a count going back to 0 redraws the triangle.
(:test)
function notificationTriangleReturnsToNormal(logger as Logger) as Boolean {
    var screen = Graphics.createBufferedBitmap({:width => toScreen(454), :height => toScreen(454)})
        .get() as BufferedBitmap;
    var normal = MIP ? 0xEEF1F3 : 0xE4F3D3;
    var face = new NotifyFace();
    try {
        Application.Storage.setValue(NOTIFY_COLOR, 1);
        face.notifications = 2;
        face.onShow();
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.drawn, 0xFFB020, "starts amber");
        var afterUnread = face.draws;

        face.notifications = 0;
        face.onExitSleep();
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.draws, afterUnread + 1, "redrawn when count returns to 0");
        Test.assertEqualMessage(face.drawn, normal, "back to normal");

        face.notifications = 1;
        face.onExitSleep();
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.draws, afterUnread + 2, "redrawn when unread arrives");
        Test.assertEqualMessage(face.drawn, 0xFFB020, "amber again");

        // With a low battery the triangle stays red, only the dots change.
        face.battery = 15;
        face.onExitSleep();
        face.onUpdate(screen.getDc());
        var red = face.draws;
        face.notifications = 0;
        face.onExitSleep();
        face.onUpdate(screen.getDc());
        Test.assertEqualMessage(face.draws, red + 1, "dots redrawn with a low battery");
    } finally {
        Application.Storage.deleteValue(NOTIFY_COLOR);
        face.onHide();
        face.free();
    }
    return true;
}

// A low battery takes over the top field only when no other field already shows it.
(:test)
function lowBatteryTakesTopField(logger as Logger) as Boolean {
    var battery = Complications.COMPLICATION_TYPE_BATTERY as Number;
    var def = setting(0);
    try {
        Test.assertEqualMessage(shownFieldFor(0, 80), def, "normal battery");
        Test.assertEqualMessage(shownFieldFor(0, 15), battery, "low battery takes top field");
        Test.assertEqualMessage(shownFieldFor(1, 15), setting(1), "other fields unchanged");

        Application.Storage.setValue(1, battery);
        Test.assertEqualMessage(shownFieldFor(0, 15), def, "another field already shows battery");
        Application.Storage.setValue(1, BATTERY_DAYS);
        Test.assertEqualMessage(shownFieldFor(0, 15), def, "another field already shows battery days");
    } finally {
        Application.Storage.deleteValue(1);
    }
    return true;
}
