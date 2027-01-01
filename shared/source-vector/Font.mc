import Toybox.Graphics;
import Toybox.Lang;

// For watches with Garmin's vector Roboto Condensed. source-bitmap has the same for the ones without.
const BITMAP_FONTS = false;

// size is the line height on a face of 454 x 454.
function font(face as String, size as Number) as FontType {
    return Graphics.getVectorFont({:face => face, :size => toScreen(size)}) as VectorFont;
}
