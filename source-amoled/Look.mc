import Toybox.Lang;

// For AMOLED: every color as it is, and a dim face while asleep. source-mip has the same for MIP displays. Both files
// are the same in TimeFirst and TimeFirst Pilot.
const MIP = false;

// The parts of gray icons that stand back.
const ICON_DIM = 0x7D868E;

// The dial while awake.
const DIAL = 0x101010;

function tone(color as Number) as Number {
    return color;
}
