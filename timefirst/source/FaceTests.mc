import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;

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
