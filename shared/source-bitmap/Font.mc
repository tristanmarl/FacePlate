import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// For watches without Garmin's vector Roboto Condensed: the same letters as pictures, made by tools/fonts.swift in the
// folder for the screen's width. source-vector has the same for the other watches.
const BITMAP_FONTS = true;

// size is the line height on a face of 454 x 454, face "RobotoCondensedBold" or "RobotoCondensedRegular". A font takes
// memory only once it is asked for.
function font(face as String, size as Number) as FontType {
    var id = face.equals("RobotoCondensedBold") ? boldFont(size) : regularFont(size);
    return WatchUi.loadResource(id) as FontType;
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
