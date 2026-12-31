import Toybox.Lang;

// For MIP displays: 64 colors, four steps each for red, green and blue. They need no light, so the face stays
// complete while asleep. source-amoled has the same for AMOLED.
const MIP = true;

const ICON_DIM = 0x555555;

const DIAL = 0x000000;

// The closest of the 64 colors. Grays stay gray and get brighter rather than darker: rounded one by one, the three
// parts of 0x7A8792 would become teal.
function tone(color as Number) as Number {
    var red = color >> 16 & 0xFF;
    var green = color >> 8 & 0xFF;
    var blue = color & 0xFF;
    if ((red - blue).abs() < 28 && (red - green).abs() < 28) {
        return ((red + green + blue) / 3 + 56) / 85 * 0x555555;
    }
    return ((red + 42) / 85 << 16 | (green + 42) / 85 << 8 | (blue + 42) / 85) * 0x55;
}
