import Toybox.Graphics;
import Toybox.Lang;

// For 454 x 454: the face draws straight to the screen. source-scaled has the same for all other sizes.
typedef Canvas as Dc;

function canvas(dc as Dc) as Canvas {
    return dc;
}

function toFace(pixels as Number) as Number {
    return pixels;
}

function toScreen(pixels as Number) as Number {
    return pixels;
}
