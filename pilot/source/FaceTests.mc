import Toybox.Complications;
import Toybox.Lang;
import Toybox.Test;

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
function iconsHaveWidths(logger as Logger) as Boolean {
    Test.assertEqual(ICON_WIDTHS.size(), FIELDS.size());
    Test.assertEqual(ICON_WIDTHS[FIELDS.indexOf(TIME)], 0);
    Test.assertEqual(ICON_WIDTHS[FIELDS.indexOf(EMPTY)], 0);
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
