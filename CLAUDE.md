# CLAUDE.md

PilotPlate is the analog sibling of `../FacePlate`: one device (`fr965`, 454 x 454 AMOLED, 128 KB), same toolchain, style, data code and icons. The rules and known facts in `../FacePlate/CLAUDE.md` apply here too. A fix in the shared code (`load`, `fieldValue`, icons, settings) belongs in both.

## State

0.1.0 builds strict without warnings and was checked in the simulator on 2026-12-27: several times of day, always-on, press and hold on the three fields, settings menu. **Nothing has been checked on a watch yet.** About 30 of 123.8 kB; a redraw takes 20 to 50 ms in the simulator.

## Decisions by Tristan

- Readability first. Inspired by a pilot's watch: triangle at 12, large numerals, wide hands. No brand name or logo anywhere.
- One value per axis: fields at 12, 9 and 6, the date at 3. No sub-dials, no second row.
- What the dial can show itself gets no field: battery in the triangle, step goal in the minute marks, next sunrise or sunset as a dot. The numbers for steps and sun are available as fields.
- Colored icons on black. No seconds hand, it would cross the data.
- Day and date in a light window at 3 like a real watch, also in always-on (without the window).
- See-through hands instead of moving the data away.

## How it works

- `SPOTS` has the centers of all data for drawing and for `onPress`.
- The triangle fills by area, not by height, hence the square root.
- Hands: black edge, `setFill(0x5CFFFFFF)`, white frame, solid root that ends before the data. After `setFill` fills ignore `setColor`, so the hands come last. `0xFFFFFFFF` is `COLOR_TRANSPARENT` (-1), not white.
