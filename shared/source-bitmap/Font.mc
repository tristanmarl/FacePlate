import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// For watches without Garmin's vector Roboto Condensed: the same letters as pictures, made by tools/fonts.swift in the
// folder for the screen's width. source-vector has the same for the other watches.
const BITMAP_FONTS = true;

// size is the line height on a face of 454 x 454, face "RobotoCondensedBold" or "RobotoCondensedRegular".
// Fonts are in the graphics memory, which can be full. loadResource() gives only a reference, and drawing with that
// crashes when there is no room. get() takes the memory here, where it can be caught, and keeps the font.
function font(face as String, size as Number) as FontType {
    var id = face.equals("RobotoCondensedBold") ? boldFont(size) : regularFont(size);
    try {
        var loaded = (WatchUi.loadResource(id) as FontReference).get();
        if (loaded != null) {
            return loaded as FontResource;
        }
    } catch (e instanceof Graphics.OutOfGraphicsMemoryException) {
        // One of Garmin's instead, they need no room.
    }
    return builtInFont(size);
}

// The largest one that is not higher. Only the time is as large as 172, and the number fonts have no letters.
function builtInFont(size as Number) as FontDefinition {
    if (size == 172) {
        return Graphics.FONT_NUMBER_THAI_HOT;
    }
    var fonts = [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY]
        as Array<FontDefinition>;
    for (var i = 0; i < fonts.size(); i++) {
        if (Graphics.getFontHeight(fonts[i]) <= toScreen(size)) {
            return fonts[i];
        }
    }
    return Graphics.FONT_XTINY;
}

// A size that has no font must not look like another one: add it here and in tools/fonts.swift.
function boldFont(size as Number) as ResourceId {
    switch (size) {
        case 172: return Rez.Fonts.bold172;
        case 72: return Rez.Fonts.bold72;
        case 60: return Rez.Fonts.bold60;
        case 48: return Rez.Fonts.bold48;
        case 44: return Rez.Fonts.bold44;
        case 43: return Rez.Fonts.bold43;
        case 41: return Rez.Fonts.bold41;
        case 40: return Rez.Fonts.bold40;
        case 38: return Rez.Fonts.bold38;
        case 36: return Rez.Fonts.bold36;
        case 32: return Rez.Fonts.bold32;
        case 28: return Rez.Fonts.bold28;
        case 24: return Rez.Fonts.bold24;
    }
    throw new Lang.InvalidValueException("No bold font of size " + size);
}

function regularFont(size as Number) as ResourceId {
    switch (size) {
        case 172: return Rez.Fonts.regular172;
        case 59: return Rez.Fonts.regular59;
        case 44: return Rez.Fonts.regular44;
        case 43: return Rez.Fonts.regular43;
        case 41: return Rez.Fonts.regular41;
        case 40: return Rez.Fonts.regular40;
        case 36: return Rez.Fonts.regular36;
        case 32: return Rez.Fonts.regular32;
        case 28: return Rez.Fonts.regular28;
        case 24: return Rez.Fonts.regular24;
    }
    throw new Lang.InvalidValueException("No regular font of size " + size);
}
