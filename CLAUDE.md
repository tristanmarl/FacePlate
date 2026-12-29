# CLAUDE.md

TimeFirst is a Monkey C Connect IQ watch face for round watches with API 5.2 or newer and a watch face memory limit of 128 KB: 32 AMOLED ids, 360 to 466 px, and 14 MIP ids with 64 colors, 240 to 280 px. `README.md` lists the watches. Tristan's watch is the Forerunner 965 (`fr965`, 454 x 454, API 5.2). Build commands are in `README.md`. Toolchain and style follow the sibling repos NextSet and coldstart (SDK 9.2.0, four spaces, typed parameters and returns, strict type check, one signing key per app).

Until 2026-12-28 the apps were called FacePlate and PilotPlate. Tristan renamed them to TimeFirst and TimeFirst Pilot before the first release. The folders on the Mac (`FacePlate`, `PilotPlate`) and the signing keys (`FacePlateDeveloperKey.der`, `PilotPlateDeveloperKey.der`) keep their old names: **never create new keys for the new names.**

## State

1.3.0 (built 2026-12-29, not submitted): always-on can show all data on AMOLED (`ALWAYS_ON` 2, off by default). Simulated 24 hours of burn-in on the fr965: no burn-in, peak luminance 4.88 % of the allowed 10 %. Computed from screenshots at 10:08: 3.4 % of full white instead of 2.3 %, so about 45 % more light. Drawing takes about 28 ms once a minute (11 ms with time and date only). Builds strict without warnings for all 46 watches. Viewed on fr965 (with a low battery too), fr265s and fenix9pro51mm; the menu also on fenix7, which does not offer it. The looks from before (awake, and time and date only with a low battery) are the same to the pixel as in 1.2.0 on the fr965. Not on a watch.

1.2.0 (submitted 2026-12-29): fields for sleep score, week and UTC, date in the watch's language, seconds can be off, symbol when the phone is out of reach, 14 MIP watches. Builds strict without warnings for all 46 watches, viewed in the simulator on fr965, fr265s, fenix847mm, fenix7, fenix7s and enduro3, not on a watch. Nobody here has a MIP watch: readability in the sun and battery there are unknown. Redraw 24 ms as before, about 36 kB on the face and 48 with the preview.

In the same version data, icons and settings moved into files that both apps share, and `tools/watch.py` replaced the loose scripts. Screenshots of the AMOLED faces before and after are the same to the pixel (both apps, awake and asleep, fr965 and fr265s).

Version 1.1.0 (arcs can be None; 0.1.0 was the beta) builds strict without errors (warnings only for the launcher icon, which is scaled from 65 to 60 or 54 px for some watches) and was checked in the fr965 simulator on 2026-12-27 (settings, fields, arcs, always-on). The looks match `docs/target.png` except where Tristan changed it later: English date, icons instead of short names, time in the center, seconds, configurable arcs in segments, one accent. Both apps build for all 32 watches. On the same day they were viewed in the simulator on every 454 px watch and, for the other sizes, on fenix 9 Pro 51 mm (466), Forerunner 265 and fenix 8 43 mm (416), Forerunner 165 (390) and 265S (360), FacePlate also on Venu 4 41 mm. Always-on was viewed on every size, press and hold gives the same result for 15 points on every size. A redraw takes about as long on the fr265 as on the fr965. Both betas run on Tristan's fr965 since 2026-12-28 (Tristan), without results so far; no other watch was tried.

Simulator numbers (`docs/simulator.png` shows the four looks):

- Memory: about 33 of 123.8 kB on the face, about 43 with the settings preview open.
- A redraw takes about 24 ms, 39 ms with a new minute, 51 ms when an arc has changed (37, 36 and 141 ms before 2026-12-28). Simulator time without the profiler, not watch time.
- Light awake: 11.0 % of full white with the gradient, 10.6 % without, 11.4 % before with colored icons and full arcs.
- Always-on: 24 h burn-in simulation without a warning, peak luminance 4.4 % (run with the German date, which is slightly shorter). Dimmed and made smaller after that run: at 10:08 it lights 7.6 % of the round screen instead of 9.1 %, with 38 % less light (computed from screenshots). All of this with blue: yellow gives about 23 % more light awake and 22 % more in always-on (computed from screenshots, 2026-12-28), still far below the 10 % limit.

## Next: on the watch (Tristan)

Normal wearing, no battery protocol: Tristan finds such numbers arbitrary. What counts is a crash, a stale or wrong value, something hard to read, a battery that is clearly empty sooner. All options stay as they are (Tristan, 2026-12-28).

## Store

Tristan submitted 1.0.0 of both apps on 2026-12-28, Garmin approved them the same day: both are public. 1.0.1 (new defaults: yellow, colored icons, battery instead of Body Battery in the top arc) is TimeFirst only, submitted the same day, before 1.0.0 was approved, and is public too. 1.1.0 and 1.2.0 of both were submitted on 2026-12-29 and were public the same day. The update form publishes the package in step 1 ("Upload and publish"), texts and pictures follow in step 2. The app page shows the new version and screen images a few minutes later, the edit form at once. From now on the list of fixed things below counts. App Migration is off: a new watch is viewed in the simulator first and comes with an update.

`docs/store/listing.md` has the texts, the order of the pictures and the answers for the form. The faces are captures of the fr965 simulator with a fixed time and fixed values. Convert screenshots from the display's color profile to sRGB, otherwise the colors are too pale. Both covers have the dark blue of the screen images as background, a colored edge looked weird (Tristan). The TimeFirst banner names the displays (AMOLED and MIP): change it when that changes. Limits: cover 500 x 500 and 300 kB, screen images 150 kB each, hero 1440 x 720 and 2 MB, title 50 characters. The 64 color device icon must be a PNG with a color table: saved as RGB like the 24 bit icon, the store takes it for the same icon and stops half way, with the app already submitted. No claims about battery life or efficiency compared with other faces, nothing was measured on a watch.

## Decisions by Tristan, do not reopen

- Time first, date second: both must read at a glance.
- Active calories, not total calories. The calories complication showed 0 on the watch with 0 active and 603 resting in Garmin Connect; the total would be `ActivityMonitor.getInfo().calories`.
- Heavily optimized, YAGNI: use a built-in SDK method instead of writing one; no unused options, no abstraction for other devices. Many watches, but one layout and no legacy maintenance (Tristan): every round watch with API 5.2 and Roboto Condensed is a line in both manifests, since 2026-12-29 the 64-color MIP watches too (Tristan, he had left them out before), with their own colors and without an always-on drawing. `minSdkVersion` stays at 5.2.0, which the fr965 needs anyway; never lower it (Descent Mk3i, Approach S70 have 5.1). Venu 3, vivoactive 5, Instinct 3 and Forerunner 255 lack Roboto Condensed.
- Draw in code. No images except the launcher icon, no bundled fonts, no network, no background service, no timers.
- Settings on the watch only. No `settings.xml`, nothing on the phone.
- Four configurable fields and two configurable arcs, only native SDK data. An arc needs a maximum: 0 to 100, a goal, or the day. Each arc can also be None (Tristan, 2026-12-29); below 20 % the red battery still takes the top arc.
- The time is centered on the screen in both modes, as a whole and not on the colon. Seconds only awake; they can be switched off (Tristan, 2026-12-29, he had decided against it that morning).
- The battery is not fixed any more: below 20 % the top arc shows it in red with icon and value (`topArc()`), unless the bottom arc or a field shows it already. Always-on then has a small dim red battery below the time.
- Each arc has an icon and its exact value (`drawArcLabel`), Tristan wants the numbers at a glance.
- One accent for the minutes, the day and both arcs. Icons are colored (default since 1.0.1) or gray (`ICON`), a setting: Tristan missed the colors for weather and sunset. Red marks a battery below 20 %, colored heart and Pulse Ox icons are red too. The arcs are segments and get lighter toward the full end (`ARC_TIPS`), except a red one. The digits stay one color (Tristan, after trying gradients in them): the minutes would come closer to the off-white hour. No gradient from yellow to cyan as on Garmin's own face. The ring of TimeFirst Pilot stays plain, its marks are too thin to show it.
- Eight accents with plain names (Tristan, they were called ice blue, lume green and neon yellow before), yellow is the default since 1.0.1 (blue before): best contrast on black (17.6) and none of the popular faces in the store shows it, orange is the common one there (covers viewed on 2026-12-28). There were sixteen, Tristan found that too many: teal, lume blue, amber, a second yellow and green and lume orange were too close to others, alpine green and olive looked gray. Green (0x78FFA2) is measured from a photo of a glowing dial that Tristan sent. Yellow (0xE8F53C) is the band of the Forerunner 970, orange the fenix 9's band, brighter (both by eye from product photos, Garmin gives no values). Every accent has a contrast of at least 7 on black. Red is kept for the low battery.
- A subtle gradient above and below the black plate, as long as it stays cheap. Depth also comes from the plate's edge lines and the digits' edge. The hour is off-white and the minutes take the accent; no pure white areas.
- Pixel shift in always-on.
- Filled digits in always-on; outlined digits are an option. They save another 36 % of the light but fade at a glance. Since 1.3.0 all data is an option too (Tristan, 2026-12-29), in gray, with thin letters and only the lit segments of the arcs. Time and date keep their place and size.
- English only, no localization: menu and field names (`NAMES`). The date is English too (`DAYS`, `MONTHS`) unless the setting "Date language" says "As on watch" (Tristan, 2026-12-29).
- A crossed out phone appears only while the phone is out of reach, without a setting. Not with Bluetooth switched off or without a phone.
- Every field has an icon, no text labels. A field can be empty.
- License of both apps: AGPL-3.0 since 2026-12-29 (Tristan), as in Liftosaur, NextSet and coldstart; MIT before, copies from then stay MIT. Take code from others only if its license fits.

## How it works

- All coordinates are pixels of a 454 x 454 display. The views draw on a `Canvas`: for 454 x 454 that is the `Dc` itself (`source-full`), for all other sizes a class that scales every call (`source-scaled`), chosen in the jungle files. A drawing method the face did not use before has to be added there, the compiler says so. Taps go through `pointOf()`, font sizes through `toScreen()`, text sizes come back through `toFace()`. `Canvas.mc` is the same in both apps. After a change of the looks, view the smallest size too (`fr265s`, 360 px).
- Shared with TimeFirst Pilot, the same file in both repos: `DataFace.mc` (data, values, icons, the base class of `FaceView`), `Settings.mc` (storage, menus, preview), `SharedTests.mc`, `Canvas.mc`, `Look.mc`, the jungle files and `tools/watch.py`. **Change one, copy it to the other**: `tools/watch.py` refuses to build while they differ. `FIELDS`, `NAMES`, defaults, choices and the drawing are each app's own.
- `tools/watch.py` builds, tests, packages and shows the face, its first lines list the commands. `show` takes any watch, setting, time, language and code change, waits until the face runs and works on a copy with its own app id. `test` runs the functions marked `(:test)`, which a normal build leaves out. End with `stop`, it restores `simulator.ini`.
- MIP: `source-mip/Look.mc` sets `MIP`, and `tone()` turns every color the `Canvas` gets into the closest of the 64, grays into gray. No gradient, no edge below the digits, one shade per arc there. Asleep it draws the whole face without seconds and reads all data again, once a minute (seen in the simulator: at second 0). "Always-on" is not in the menu.
- `onShow` reads the settings, `load()` reads all data once per wake-up (`onShow`, `onExitSleep`). Only the heart rate is read on every redraw, if a field shows it: the live value, and Garmin's complication if there is none (the simulator never has a live one, without the fallback it showed "--"). No complication subscription, so nothing wakes the code while asleep.
- `setting(index)`: 0 to 3 are the fields (a complication type), 4 is the accent (the color itself), 5 always-on (0 filled digits, 1 outlined, 2 filled with all data), 9 the language of the date (0 English, 1 the watch's), 10 the seconds (0 off, 1 on), 6 and 7 the top and bottom arc (a complication type from `ARCS`, `EMPTY` for none; `_arcs` is -1 then, so that the cached background notices), 8 the icons (0 gray, 1 colored). `arcValue()` returns percent; `COMPLICATION_TYPE_SUNRISE` as an arc means daylight, empty at night.
- `FaceDelegate.typeAt()` maps the touch point to the top arc (y up to 85), the date (y 86 to 190, calendar), a field (y 230 to 395, split at 345 and x 227) or the bottom arc (below) and `openApp()` calls `Complications.exitTo`. While the top arc shows a low battery, it opens the battery. The rows follow the positions in `onUpdate`; change both together. The date and the upper fields reach into the time on purpose, their own rows are only 3 to 6 mm high. A unit test (`FaceTests.mc`) checks all positions; the middle of the time does nothing.
- Values from 10000 are short in the fields, 12840 is 12.8k, rounded down (`shorten()`): five digits touch the next icon. The arc label shows the exact steps.
- The menu shows the current choice below each setting (`choiceName()`).
- A look (accent, icons, always-on) is chosen on the face itself: `PreviewView` draws a `FaceView`, because a watch face cannot be pushed, and `setting()` returns the tried value meanwhile. A tap on the arrows tries the next one (`onTap`, `onSelect` does not tell where a tap was), START or a tap elsewhere stores it, BACK does not. Data is chosen from a list.
- Names were reviewed on 2026-12-29 (Tristan): "None" where data is chosen, "Off" where something is switched off, both last. A name in the preview has room for about 11 letters on the smallest watch ("Shows through" was too wide).
- The menu order is in `getSettingsView()`: looks first, then the data as on the face, rarely used things last. Both apps use the same order and names.
- After the first release these are fixed: the app ids and signing keys, the setting numbers (new ones go to the end), what 0, 1 and 2 mean for a look, `RAIN`, and `DEFAULTS` (only changed settings are stored, so a new default changes the face of everyone who never touched it). Free to change: names, order, new or removed choices. `setting()` reads a value that `choiceValues()` does not offer as not set. A changed shade in `ACCENTS` is a new color, whoever had it gets the default.
- Some fields are not complications: `EMPTY` (Garmin's invalid type, "None" in all menus, "Empty" before 1.1.0) and own numbers from 1000: `RAIN` (from `Weather`), `WEEK` (ISO, checked for 660 days) and `UTC`, in Pilot also `TIME`. The times are read again with every minute. `fieldValue()` handles them and the recovery time (hours, from `ActivityMonitor`) before it asks for a complication, `open()` sends rain to the weather and the week to the calendar, and ignores the times and an empty field.
- `FIELDS` and `NAMES` can be reordered freely, the watch stores the type.
- `SLEEP_SCORE` is the number 42 instead of Garmin's name, which would crash the 26 watches with API 5.2. The menu offers it only if the complication exists (20 watches).
- The names of days and months come from `FORMAT_MEDIUM`, checked in all 36 languages of the simulator. They can be long, written out or end with a dot, hence `capitals()` and the smaller font for wide dates. `ENGLISH_ONLY` lists the languages that Roboto cannot write, and Vietnamese ("Thứ 2").
- Units: Garmin's complications deliver metric values, `fieldValue()` converts temperature, altitude and run distance to the watch's units. `hourText()` follows the 12/24 hour setting, without AM/PM.
- `_asleep` selects the always-on drawing: date and time, shifted one step a minute through 16 places within 4 px. With all data `load()` runs once a minute, and `_dim` is set while arcs and values are drawn: `shade()` and `tint()` make the icons gray and darker. Pilot never sets it, it draws its finished dial with a dark tint.
- Scalable fonts on the fr965: `RobotoCondensedBold`, `RobotoCondensedRegular`, `RobotoRegular`, `RobotoItalic`. There is no lighter weight, which is why always-on uses smaller text.

## Known facts

- `_back` keeps the background (drawn once), the arcs and the plate with the time. **Anything new in there must go into `_shownArcs` or `_shownTime`**, or it stays old. `drawArcs()` paints over the plate, so the time follows. Date, labels and fields are drawn every time: they lie on the gradient and would need a second bitmap (10 instead of 24 ms, but 57 instead of 39 ms with a new minute).
- `drawArc` cuts angles to whole degrees, hence segments of 3 degrees with a gap of 1. Separate black lines for the gaps took 63 ms, all segments together take 13.
- The display has 16 bit colors, dark gradients show steps. `DITHER` hides them.
- `:size` of `getVectorFont` is the line height, not the em size: 1.172 times the em size for Roboto.
- Garmin's labels follow the watch language and `getIcon()` is null for native complications, hence `NAMES` (same order as `FIELDS`) and the drawn icons.
- The compiler accepts constants the watch does not know, and the app then crashes at start: `COMPLICATION_TYPE_SLEEP_SCORE` needs API 6.0.2, which the fenix 8 has and the fr965 does not. Code must run on API 5.2. The simulator writes the reason to `$TMPDIR/com.garmin.connectiq/GARMIN/APPS/LOGS/CIQ_LOG.YML`.
- Burn-in rule since the Venu 2, so for all AMOLED watches here: always-on must stay below 10 % luminance (File > View Screen Heat Map). It counts brightness, not lit pixels: that was the rule of the first Venu.
- `monkeyc` writes `gen` and `mir` next to its output. Two at once in one output folder crash or swap their outputs, with a folder each they are fine: six builds were byte for byte the same as one after the other, one pair of store packages takes about a minute (2026-12-29). Not more than three at once, the Mac has 8 GB: all four packages together took longer than two pairs.
- Restart the simulator before loading another build, a stale one keeps showing the old one. It saves settings only with File > Kill App. Settings > Trigger App Settings opens the menu of the face, Settings > Display Mode puts it to sleep and wakes it, Connection Type > BLE takes the phone away. The language is `Language=` in `simulator.ini` (7 German, 9 Hungarian, 15 Russian), read at start.
- MIP watches with API 5.2 but without scalable fonts (fr255 family) or with less memory and two colors (Instinct) stay out, as does everything below API 5.2 (fenix 6, fr245, fr945).
- `WatchFaceConfig` (Garmin's own watch face editor) does not support the fr965.
- `drawArc` draws a full circle when both angles are equal.
- The simulator reports intensity minutes for the day, the watch for the week.
- The simulator invents a new Body Battery and stress value on every read, so an arc and its number differ there.
- If a field stays stale without a subscription, subscribe to that type only.

## Rules

- Never commit, print or upload signing keys. Do not check in `bin/` or SDK files.
- Do not create a remote, push or publish to the store unless Tristan asks.
- Report simulator and watch results separately; never claim a watch check that did not happen.
