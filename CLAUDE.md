# CLAUDE.md

FacePlate is a Monkey C Connect IQ watch face for one device, the Forerunner 965 (`fr965`, 454 x 454 AMOLED, API 5.2, watch face memory limit 128 KB). Build commands are in `README.md`. Toolchain and style follow the sibling repos NextSet and coldstart (SDK 9.2.0, four spaces, typed parameters and returns, strict type check, one signing key per app).

## State

Version 0.1.0 builds strict without errors or warnings and was checked in the fr965 simulator on 2026-12-27 (settings, all 14 fields, always-on). The looks match `docs/target.png` except where Tristan changed it later: English date, icons instead of short names, black instead of the shaded surfaces. **Nothing has been checked on a watch yet.**

Simulator numbers (`docs/simulator.png` shows the four looks):

- Memory: 22.5 of 123.8 kB on the face, a few kB more with the field menu open.
- Profiler: `onUpdate` 67 ms on average over 19 redraws (74 ms with the former gradient), most of it text; `load()` 0.2 ms per wake-up. Simulator time, not watch time.
- Always-on: 24 h burn-in simulation without a warning, peak luminance 4.4 % (run with the German date, which is slightly shorter). Dimmed and made smaller after that run: at 10:08 it lights 7.6 % of the round screen instead of 9.1 %, with 38 % less light (computed from screenshots).

## Next: on the watch (Tristan)

Icons readable at a glance, fields without a subscription stay current, press and hold opens an app for every field type in use, the battery and the steps, two full days of battery use.

## Decisions by Tristan, do not reopen

- Time first, date second: both must read at a glance.
- Active calories, not total calories. The calories complication showed 0 on the watch with 0 active and 603 resting in Garmin Connect; the total would be `ActivityMonitor.getInfo().calories`.
- Heavily optimized, YAGNI: use a built-in SDK method instead of writing one; no unused options, no abstraction for other devices.
- Draw in code. No images except the launcher icon, no bundled fonts, no network, no background service, no timers.
- Settings on the watch only. No `settings.xml`, nothing on the phone.
- Four configurable fields, only native SDK data. Battery and steps stay fixed because their arcs need a maximum.
- No gradient: black background. Depth comes from the plate's edge lines and the digits' edge. The hour is off-white and the minutes take the accent; no pure white areas.
- Pixel shift in always-on.
- Filled digits in always-on; outlined digits are an option. They save another 36 % of the light but fade at a glance.
- English only, no localization: menu, field names and date (`NAMES`, `DAYS`, `MONTHS`).
- Every field has an icon, no text labels.

## How it works

- `onShow` reads the settings, `load()` reads all data once per wake-up (`onShow`, `onExitSleep`). Only the heart rate is read on every redraw. No complication subscription, so nothing wakes the code while asleep.
- `setting(index)`: 0 to 3 are the fields (a complication type), 4 is the accent (index in `ACCENTS`), 5 the always-on digits (0 filled, 1 outlined).
- `FaceDelegate.onPress` maps the touch point to the battery (y up to 72), a field (y 272 to 362, split at 317 and x 227) or the steps (below) and calls `Complications.exitTo`. The rows follow the positions in `onUpdate`; change both together. All six positions were checked in the simulator; date and time do nothing.
- Units: Garmin's complications deliver metric values, `fieldValue()` converts temperature and altitude to the watch's units. `hourText()` follows the 12/24 hour setting, without AM/PM.
- `_asleep` selects the always-on drawing: date and time, shifted one step a minute through 16 places within 4 px.
- Scalable fonts on the fr965: `RobotoCondensedBold`, `RobotoCondensedRegular`, `RobotoRegular`, `RobotoItalic`. There is no lighter weight, which is why always-on uses smaller text.

## Known facts

- `:size` of `getVectorFont` is the line height, not the em size: 1.172 times the em size for Roboto.
- Garmin's labels follow the watch language and `getIcon()` is null for native complications, hence `NAMES` (same order as `FIELDS`) and the drawn icons.
- Burn-in rule on the fr965: always-on must stay below 10 % luminance (File > View Screen Heat Map).
- Never run two `monkeyc` at once: they crash or swap their outputs. Restart the simulator before loading another build, a stale one keeps showing the old one.
- `WatchFaceConfig` (Garmin's own watch face editor) does not support the fr965.
- `drawArc` draws a full circle when both angles are equal; `drawArc` in `FaceView` skips empty parts.
- The simulator reports intensity minutes for the day, the watch for the week.
- If a field stays stale without a subscription, subscribe to that type only.

## Rules

- Never commit, print or upload signing keys. Do not check in `bin/` or SDK files.
- Do not create a remote, push or publish to the store unless Tristan asks.
- Report simulator and watch results separately; never claim a watch check that did not happen.
