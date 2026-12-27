# CLAUDE.md

FacePlate is a Monkey C Connect IQ watch face for one device, the Forerunner 965 (`fr965`, 454 x 454 AMOLED, API 5.2, watch face memory limit 128 KB). Build commands are in `README.md`. Toolchain and style follow the sibling repos NextSet and coldstart (SDK 9.2.0, four spaces, typed parameters and returns, strict type check, one signing key per app).

## State

Version 0.1.0 has **never been compiled**. It was written against the API docs without the SDK; only the syntax was checked, and the drawing code was run in a JavaScript stand-in for `Dc`. `docs/target.png` is that output and the look to match: active, always-on, other fields, night with low battery.

## First tasks, in this order

1. Build strict and fix every error and warning. If the key is missing, create it as in `README.md`; never overwrite an existing one.
2. Run in the simulator and compare with `docs/target.png`. Most likely to be off: glyph size of the scalable fonts (`:size` in `FaceView.initialize`) and with it the fit on the plate (y 128 to 272).
3. Check the settings: Customize > field or accent > choice is stored, applied on return, and the current choice has the focus.
4. Try all 14 entries of `FIELDS`: value, long name in the menu, short name next to the value (meant to be up to five characters; must not overlap the neighbor field).
5. Always-on: burn-in heat map over 24 h without a warning; at most 10 % of the pixels lit (00:00 is the worst case, about 9 % in the stand-in).
6. Record memory use and profiler numbers in this file.
7. On the watch (Tristan): German day and month names, fields without a subscription stay current, two full days of battery use.

## Decisions by Tristan, do not reopen

- Time first, date second: both must read at a glance.
- Total calories, not active calories.
- Heavily optimized, YAGNI: use a built-in SDK method instead of writing one; no unused options, no abstraction for other devices.
- Draw in code. No images except the launcher icon, no bundled fonts, no network, no background service, no timers.
- Settings on the watch only. No `settings.xml`, nothing on the phone.
- Four configurable fields, only native SDK data. Battery and steps stay fixed because their arcs need a maximum.
- Depth comes from the raised plate and the digits' edge. The hour is off-white and the minutes take the accent; no pure white areas.
- Pixel shift in always-on.

## How it works

- `onShow` reads the settings and field names, `load()` reads all data once per wake-up (`onShow`, `onExitSleep`). Only the heart rate is read on every redraw. No complication subscription, so nothing wakes the code while asleep.
- `setting(index)`: 0 to 3 are the fields (a complication type), 4 is the accent (index in `ACCENTS`).
- `_asleep` selects the always-on drawing: four texts, shifted one step a minute through 16 places within 4 px.
- Scalable fonts on the fr965: `RobotoCondensedBold`, `RobotoCondensedRegular`, `RobotoRegular`, `RobotoItalic`. There is no lighter weight, which is why always-on uses smaller text.

## Known facts

- `WatchFaceConfig` (Garmin's own watch face editor) does not support the fr965.
- `drawArc` draws a full circle when both angles are equal; `drawArc` in `FaceView` skips empty parts.
- The simulator reports intensity minutes for the day, the watch for the week.
- If a field stays stale without a subscription, subscribe to that type only.

## Rules

- Never commit, print or upload signing keys. Do not check in `bin/` or SDK files.
- Do not create a remote, push or publish to the store unless Tristan asks.
- Report simulator and watch results separately; never claim a watch check that did not happen.
