# CLAUDE.md

FacePlate is a Monkey C Connect IQ watch face for one device, the Forerunner 965 (`fr965`, 454 x 454 AMOLED, API 5.2, watch face memory limit 128 KB). Build commands are in `README.md`. Toolchain and style follow the sibling repos NextSet and coldstart (SDK 9.2.0, four spaces, typed parameters and returns, strict type check, one signing key per app).

## State

Version 0.1.0 builds strict without errors or warnings and was checked in the fr965 simulator on 2026-12-27 (settings, fields, arcs, always-on). The looks match `docs/target.png` except where Tristan changed it later: English date, icons instead of short names, time in the center, seconds, configurable arcs in segments, one accent. **Nothing has been checked on a watch yet.**

Simulator numbers (`docs/simulator.png` shows the four looks):

- Memory: about 36 of 123.8 kB on the face, about 53 with the settings preview open.
- A redraw takes about 28 ms (26 ms before the segments and the gradient), 128 ms when an arc has changed. Simulator time without the profiler, not watch time.
- Light awake: 11.0 % of full white with the gradient, 10.6 % without, 11.4 % before with colored icons and full arcs.
- Always-on: 24 h burn-in simulation without a warning, peak luminance 4.4 % (run with the German date, which is slightly shorter). Dimmed and made smaller after that run: at 10:08 it lights 7.6 % of the round screen instead of 9.1 %, with 38 % less light (computed from screenshots).

## Next: on the watch (Tristan)

Icons readable at a glance, fields without a subscription stay current, press and hold opens an app for every field type in use, the arcs, two full days of battery use.

## Decisions by Tristan, do not reopen

- Time first, date second: both must read at a glance.
- Active calories, not total calories. The calories complication showed 0 on the watch with 0 active and 603 resting in Garmin Connect; the total would be `ActivityMonitor.getInfo().calories`.
- Heavily optimized, YAGNI: use a built-in SDK method instead of writing one; no unused options, no abstraction for other devices.
- Draw in code. No images except the launcher icon, no bundled fonts, no network, no background service, no timers.
- Settings on the watch only. No `settings.xml`, nothing on the phone.
- Four configurable fields and two configurable arcs, only native SDK data. An arc needs a maximum: 0 to 100, a goal, or the day.
- The time is centered on the screen in both modes, as a whole and not on the colon. Seconds only awake.
- The battery is not fixed any more: below 20 % the top arc shows it in red with icon and value (`topArc()`), unless the bottom arc or a field shows it already. Always-on then has a small dim red battery below the time.
- Each arc has an icon and its exact value (`drawArcLabel`), Tristan wants the numbers at a glance.
- One accent for the minutes, the day and both arcs. Icons are neutral (`ICON`, default) or colored, a setting: Tristan missed the colors for weather and sunset. Red marks a battery below 20 %, colored heart and Pulse Ox icons are red too. The arcs are segments.
- Sixteen accents. Lume green is measured from a photo of a glowing dial that Tristan sent, lume blue and orange are just as pale. Alpine green and olive follow the stone Alpengrün by Strasser and its veins, lighter and more colorful, because the real tone looks gray on black: every accent has a contrast of at least 7 on black. Red is kept for the low battery. Neon yellow is the band of the Forerunner 970, orange the fenix 9's band, brighter (both by eye from product photos, Garmin gives no values).
- A subtle gradient above and below the black plate, as long as it stays cheap. Depth also comes from the plate's edge lines and the digits' edge. The hour is off-white and the minutes take the accent; no pure white areas.
- Pixel shift in always-on.
- Filled digits in always-on; outlined digits are an option. They save another 36 % of the light but fade at a glance.
- English only, no localization: menu, field names and date (`NAMES`, `DAYS`, `MONTHS`).
- Every field has an icon, no text labels. A field can be empty.
- MIT license, as in NextSet.

## How it works

- `onShow` reads the settings, `load()` reads all data once per wake-up (`onShow`, `onExitSleep`). Only the heart rate is read on every redraw: the live value, and Garmin's complication if there is none (the simulator never has a live one, without the fallback it showed "--"). No complication subscription, so nothing wakes the code while asleep.
- `setting(index)`: 0 to 3 are the fields (a complication type), 4 is the accent (index in `ACCENTS`), 5 the always-on digits (0 filled, 1 outlined), 6 and 7 the top and bottom arc (a complication type from `ARCS`), 8 the icons (0 neutral, 1 colored). `arcValue()` returns percent; `COMPLICATION_TYPE_SUNRISE` as an arc means daylight, empty at night.
- `FaceDelegate.onPress` maps the touch point to the top arc (y up to 85), the date (y 86 to 190, calendar), a field (y 230 to 395, split at 345 and x 227) or the bottom arc (below) and calls `Complications.exitTo`. While the top arc shows a low battery, it opens the battery. The rows follow the positions in `onUpdate`; change both together. The date and the upper fields reach into the time on purpose, their own rows are only 3 to 6 mm high. All positions were checked in the simulator by calling `onPress` with test points; the middle of the time does nothing.
- Values from 10000 are short in the fields, 12840 is 12.8k, rounded down (`shorten()`): five digits touch the next icon. The arc label shows the exact steps.
- The menu shows the current choice below each setting (`choiceName()`).
- A look (no complication types in `choiceTypes()`) is chosen on the face itself: `PreviewView` draws a `FaceView`, because a watch face cannot be pushed, and `setting()` returns the tried value meanwhile. A tap on the arrows tries the next one (`onTap`, `onSelect` does not tell where a tap was), START or a tap elsewhere stores it, BACK does not. Data is chosen from a list.
- The menu order is in `getSettingsView()`: looks first, then the data as on the face, rarely used things last. The setting numbers are stored on the watch, never renumber them; new ones go to the end. The same holds for `ACCENTS`. Both apps use the same order and names.
- Two fields are not complications: `EMPTY` (Garmin's invalid type) and `RAIN` (own number 1000, from `Weather`). `fieldValue()` handles them and the recovery time (hours, from `ActivityMonitor`) before it asks for a complication, `open()` sends rain to the weather and ignores an empty field.
- `FIELDS` and `NAMES` can be reordered freely, the watch stores the type.
- Units: Garmin's complications deliver metric values, `fieldValue()` converts temperature, altitude and run distance to the watch's units. `hourText()` follows the 12/24 hour setting, without AM/PM.
- `_asleep` selects the always-on drawing: date and time, shifted one step a minute through 16 places within 4 px.
- Scalable fonts on the fr965: `RobotoCondensedBold`, `RobotoCondensedRegular`, `RobotoRegular`, `RobotoItalic`. There is no lighter weight, which is why always-on uses smaller text.

## Known facts

- `_back` keeps the background with the arcs until a segment or a color changes. Text stays out of it: drawing text into a bitmap is slow (the whole face took 106 ms instead of 32).
- The display has 16 bit colors, dark gradients show steps. `DITHER` hides them.
- `:size` of `getVectorFont` is the line height, not the em size: 1.172 times the em size for Roboto.
- Garmin's labels follow the watch language and `getIcon()` is null for native complications, hence `NAMES` (same order as `FIELDS`) and the drawn icons.
- The compiler accepts constants the watch does not know, and the app then crashes at start: `COMPLICATION_TYPE_SLEEP_SCORE` needs API 6.0.2. The simulator writes the reason to `$TMPDIR/com.garmin.connectiq/GARMIN/APPS/LOGS/CIQ_LOG.YML`.
- Burn-in rule on the fr965: always-on must stay below 10 % luminance (File > View Screen Heat Map).
- Never run two `monkeyc` at once: they crash or swap their outputs. Restart the simulator before loading another build, a stale one keeps showing the old one.
- `WatchFaceConfig` (Garmin's own watch face editor) does not support the fr965.
- `drawArc` draws a full circle when both angles are equal; `drawArc` in `FaceView` skips empty parts.
- The simulator reports intensity minutes for the day, the watch for the week.
- The simulator invents a new Body Battery and stress value on every read, so an arc and its number differ there.
- If a field stays stale without a subscription, subscribe to that type only.

## Rules

- Never commit, print or upload signing keys. Do not check in `bin/` or SDK files.
- Do not create a remote, push or publish to the store unless Tristan asks.
- Report simulator and watch results separately; never claim a watch check that did not happen.
