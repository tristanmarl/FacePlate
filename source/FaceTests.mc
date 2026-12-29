import Toybox.Complications;
import Toybox.Lang;
import Toybox.Test;

// Only in test builds. Press and hold: the middle of everything on the face finds what is drawn there.
(:test)
function pressFindsTheField(logger as Logger) as Boolean {
    var delegate = new FaceDelegate();
    var date = Complications.COMPLICATION_TYPE_CALENDAR_EVENTS as Number;
    // x, y, expected.
    var points = [
        [227, 55, topArc()], [227, 115, date], [100, 120, date], [106, 325, setting(0)], [300, 325, setting(1)],
        [106, 365, setting(2)], [300, 365, setting(3)], [227, 405, setting(BOTTOM_ARC)], [227, 210, EMPTY],
        // The upper fields reach into the time, a finger is wider than they are high.
        [106, 240, setting(0)], [300, 240, setting(1)]
    ] as Array<Array<Number> >;
    for (var i = 0; i < points.size(); i++) {
        var point = points[i];
        Test.assertEqualMessage(delegate.typeAt(point[0], point[1]), point[2], point.toString());
    }
    return true;
}
