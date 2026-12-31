import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// For all sizes but 454 x 454: the face keeps the coordinates of 454 x 454 and the canvas scales every call.
// It has only what the face uses, a new drawing method has to be added here.
const SCALE = System.getDeviceSettings().screenWidth / 454.0;

function canvas(dc as Dc) as Canvas {
    return new Canvas(dc);
}

function toFace(pixels as Number) as Number {
    return Math.round(pixels / SCALE).toNumber();
}

function toScreen(value as Numeric) as Number {
    return Math.round(value * SCALE).toNumber();
}

class Canvas {
    private var _dc as Dc;

    function initialize(dc as Dc) {
        _dc = dc;
    }

    function setAntiAlias(enabled as Boolean) as Void {
        _dc.setAntiAlias(enabled);
    }

    function clear() as Void {
        _dc.clear();
    }

    function setColor(foreground as ColorType, background as ColorType) as Void {
        _dc.setColor(tone(foreground as Number), background);
    }

    function setFill(color as ColorType) as Void {
        _dc.setFill(color);
    }

    function setPenWidth(width as Number) as Void {
        _dc.setPenWidth(toScreen(width));
    }

    function drawBitmap(x as Number, y as Number, bitmap as BufferedBitmap) as Void {
        _dc.drawBitmap(x, y, bitmap);
    }

    // The bitmap is as large as the screen, only its place is scaled.
    function drawBitmap2(x as Number, y as Number, bitmap as BufferedBitmap, options as { :tintColor as ColorType })
            as Void {
        _dc.drawBitmap2(toScreen(x), toScreen(y), bitmap, options);
    }

    function getTextWidthInPixels(value as String, font as FontType) as Number {
        return toFace(_dc.getTextWidthInPixels(value, font));
    }

    function drawText(x as Number, y as Number, font as FontType, value as String, justify as Number) as Void {
        _dc.drawText(toScreen(x), toScreen(y), font, value, justify as TextJustification);
    }

    function drawLine(x1 as Numeric, y1 as Numeric, x2 as Numeric, y2 as Numeric) as Void {
        _dc.drawLine(x1 * SCALE, y1 * SCALE, x2 * SCALE, y2 * SCALE);
    }

    function drawArc(x as Numeric, y as Numeric, radius as Number, direction as ArcDirection, from as Number,
            to as Number) as Void {
        _dc.drawArc(x * SCALE, y * SCALE, toScreen(radius), direction, from, to);
    }

    function drawCircle(x as Numeric, y as Numeric, radius as Number) as Void {
        _dc.drawCircle(x * SCALE, y * SCALE, toScreen(radius));
    }

    function fillCircle(x as Numeric, y as Numeric, radius as Number) as Void {
        _dc.fillCircle(x * SCALE, y * SCALE, toScreen(radius));
    }

    // The edges are rounded, not the size, so that neighbors still touch.
    function fillRectangle(x as Number, y as Number, width as Number, height as Number) as Void {
        var left = toScreen(x);
        var top = toScreen(y);
        var down = toScreen(y + height) - top;
        if (down > 0) {
            _dc.fillRectangle(left, top, toScreen(x + width) - left, down);
        }
    }

    function fillRoundedRectangle(x as Number, y as Number, width as Number, height as Number,
            radius as Number) as Void {
        var left = toScreen(x);
        var top = toScreen(y);
        _dc.fillRoundedRectangle(left, top, toScreen(x + width) - left, toScreen(y + height) - top, toScreen(radius));
    }

    function drawRoundedRectangle(x as Number, y as Number, width as Number, height as Number,
            radius as Number) as Void {
        var left = toScreen(x);
        var top = toScreen(y);
        _dc.drawRoundedRectangle(left, top, toScreen(x + width) - left, toScreen(y + height) - top, toScreen(radius));
    }

    function fillPolygon(points as Array<Point2D>) as Void {
        var scaled = [] as Array<Point2D>;
        for (var i = 0; i < points.size(); i++) {
            scaled.add([points[i][0] * SCALE, points[i][1] * SCALE] as Point2D);
        }
        _dc.fillPolygon(scaled);
    }

    function setClip(x as Number, y as Number, width as Number, height as Number) as Void {
        var left = toScreen(x);
        var top = toScreen(y);
        _dc.setClip(left, top, toScreen(x + width) - left, toScreen(y + height) - top);
    }

    function clearClip() as Void {
        _dc.clearClip();
    }
}
