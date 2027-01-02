# Changelog

What changed in each version and what was checked, the newest first. These are working notes, moved here unchanged from `CLAUDE.md`: "decisions", "Known facts" and "How it works" are sections there. The texts for users are in `docs/store/listing.md` of each app.

## TimeFirst 1.14.0, TimeFirst Pilot 1.14.0

Ready to submit on 2027-01-02.

Both apps:

- Three new fields: battery days (`BATTERY_DAYS = 1007`, from `System.getSystemStats().batteryInDays`, hours below a day, red below 20 %, opens the battery app), air pressure (`COMPLICATION_TYPE_SEA_LEVEL_PRESSURE`, hPa or inHg with statute temperature units, hidden on watches without a barometer), and solar (`COMPLICATION_TYPE_SOLAR_INPUT`, hidden on non-solar watches, also available as an arc in TimeFirst and on the minute ring and triangle in Pilot).
- `lacks()` only calls `ActivityMonitor.getInfo()` for barometer/recovery checks instead of for every entry in `choiceList()`.
- Low-battery takeover extracted into `topArcFor()` (TimeFirst) and `shownFieldFor()` (Pilot), also counting `BATTERY_DAYS` as showing battery.

TimeFirst:

- "Notification bell" (setting 15, a switch below "Small battery", off by default): draws the amber bell outline above the seconds while unread notifications > 0 (always amber even with gray icons, stacked above the crossed-out phone when disconnected, dimmed 30 % in Normal always-on and full amber in Bright). Off, the notification count is not read.
- Fixed: Time & Date always-on now re-reads the battery once a minute (`loadBattery()`), so a battery dropping below 20 % while asleep still warns without waking up.

Simulator, 2027-01-02: unit tests passed for TimeFirst on fr965, fr70, fenix7, fr255s, vivoactive5 and enduro3 (23/23 after adding `NOTIFY_BELL` on fr965, fr70, fenix7 and fr255s; 22/22 before on vivoactive5 and enduro3) and for Pilot on fr965, fr70, vivoactive5 and enduro3 (22/22). New tests `aodRefreshesBattery` (verified failing before the fix), `lowBatteryTakesTopArc`, `lowBatteryTakesTopField`, `batteryDaysAndPressureFormat`, `deviceCapabilitiesMatchMenu` and `notificationBellFollowsRules`. Confirmed solar shown on enduro3 and hidden on fr965/fr70/vivoactive5, air pressure shown on fr965/enduro3 and hidden on fr70/vivoactive5. Viewed TimeFirst on fr965 with the bell and new fields. Store and beta packages for all 55 watches built without warnings; `era` showed no crash reports for either published app. Burn-in simulation not re-run. Not tested on a watch.

## TimeFirst Pilot 1.13.1

Submitted on 2027-01-01.

Pilot: "Notification color" turns the outline of the triangle and the two dots amber, the fill keeps its color (Tristan, from pictures). With a low battery the triangle is red and the dots stay amber. The dots are drawn with the triangle now, not with the dial.

Simulator: unit tests passed for Pilot on fr965, fr70 and fenix7, the new test also covers the dots with a low battery. Viewed with a forced count on fr965 (awake, always-on with a low battery), fr265s and fr255s. Packages for all 55 watches built. Not on a watch.

## TimeFirst Pilot 1.13.0

Submitted on 2027-01-01.

Pilot: "Notification color" (setting 16, a switch below "Triangle", off by default), asked for by a user. While there are unread notifications the triangle is amber, its fill still shows its value. A low battery stays red. Off, the count is not read.

Both apps: the amber of icons and sun dot has one name (`AMBER`), same color.

Simulator, 2027-01-01: unit tests passed for Pilot on fr965, fr70 and fenix7, for TimeFirst on fr965. New tests `notificationColorFollowsRules` and `notificationTriangleReturnsToNormal`, both fail on fr965 without the color in `_shownTriangle`. Viewed with a forced count on fr965 (awake, always-on with the hands, Bright and the whole dial), fr265s and fr255s. Packages for all 55 watches built, `era` showed no crash reports. Not measured: the time of the extra read. Not on a watch.

## TimeFirst 1.13.1, TimeFirst Pilot 1.12.1

Submitted on 2027-01-01.

Both apps: no crash any more on the nine watches with bundled fonts when the graphics memory is full. `font()` takes the memory with `get()` where it can be caught, and uses a Garmin font if there is none. That one stays until the face starts again. New unit test `fullMemoryDraws`, in both apps; with the old `Font.mc` it fails on vivoactive5, with the new one it passes.

Simulator: unit tests of both apps passed on fr255s, fr255, venu3, venu3s, vivoactive5, instinct3amoled50mm, fr965 and fr70. Viewed with full memory: TimeFirst on vivoactive5 and fr255s, Pilot on fr255s, all readable and nothing overlaps; with normal memory TimeFirst on venu3, with the bundled letters as before. The heaviest redraw uses at most 19 % of the watchdog on fr255 and fr255s, measured before the change. Packages for all 55 watches built, `era` showed no crash reports for the published versions. Not on a watch.

## TimeFirst 1.13.0, TimeFirst Pilot 1.12.0

Submitted on 2027-01-01.

Both apps, nine more watches (Tristan, 2027-01-01), 55 now: Forerunner 255, 255 Music, 255S, 255S Music, Venu 3, 3S, vívoactive 5, Instinct 3 AMOLED 45 and 50 mm. They lack a scalable Roboto Condensed, so their builds carry it as bitmap fonts (`tools/fonts.swift`, `shared/fonts-…`). All others ask the watch for it as before. The files of the nine are larger for it, 180 to 385 kB instead of about 35 (fr965).

- 218 px is the new smallest screen. Lines of the icons are at least 2 px wide there, 1 px looked pale.
- "Recovery time" is not in the menu on Venu 3, 3S and vívoactive 5, "Floors climbed" not on vívoactive 5, Forerunner 70 and vívoactive 6: those watches do not have the values.
- `tools/bench.py fonts` compares the watch's letters with the bundled ones on the fr965.

Simulator: unit tests of both apps passed on fr255s, fr255, venu3, venu3s, vivoactive5, instinct3amoled50mm, fr965 and fr70. fr255m, fr255sm and instinct3amoled45mm were only built, they have the fonts and the screen of a tested one. Viewed: TimeFirst on fr255s, venu3 and vivoactive5, Pilot on fr255s and venu3, also with accents and Cyrillic in the date. Memory on fr255 and venu3 with the preview open: at most 82.6 of 126.8 kB, and all pictures could be made. Cost of the bundled fonts on the fr965: TimeFirst 7 to 16 ms more per redraw and 46 more for the first one, Pilot up to 10 and 57 (`docs/performance.md`). Not on one of the nine watches yet, burn-in not run again: always-on draws the same letters. Packages for all 55 watches built, `era` showed no crash reports for 1.12.0 and 1.11.1. Released without a check on one of the nine watches.

## TimeFirst 1.12.0, TimeFirst Pilot 1.11.1

Submitted on 2027-01-01.

Pilot: gray icons are 15 % darker than `ICON` instead of 30 % (Tristan, 2027-01-01, chosen from pictures of 30, 15 and 0 %). As thin outlines, new in 1.11.0, the cloud and the shoe faded into the dial. Only awake on AMOLED, always-on and MIP stay the same. Simulator: unit tests passed on fr965, the face viewed there. Not on a watch yet.

TimeFirst: the time in always-on is as large as awake (172 instead of 148), still thin, always in the colors of the awake face and with a darker date. The setting "Always-on color" is gone (Tristan, fewer options; number 13 stays unused), Pilot keeps it. Normal is 34 % darker than awake, Bright 10 %. Light at 10:08, time and date, computed from simulator captures on the fr965, before to now: Normal 1.6 to 2.7 % of full white, Bright 5.6 to 5.3, with all data 3.5 and 6.1. `glow()`, `GLOW` and `NIGHT` are only in Pilot now, whose look is the same, and each app has its own `alwaysOnMenu()`. 24 hours simulated on the fr965 in yellow, Bright, all data and full arcs: no burn-in, peak 6.89 % of the allowed 10 %. Unit tests passed on fr965 in both apps, always-on viewed on fr965 and fr265s. Not on a watch yet.

Packages for all 46 watches built without warnings, unit tests passed also on fr70 and fenix7s in both apps. `era` showed no crash reports for 1.11.0. Released without a check on a watch.

## 1.11.0

Submitted on 2027-01-01, both apps.

TimeFirst has a new layout (Tristan, sketched on 2027-01-01), see the decisions in `CLAUDE.md`: Body Battery in the top arc, icon and value in a gap of each arc, a small curved battery at 9 o'clock with a switch (setting 14), larger fields that make room when one is None, "Field 1" to "Field 4" in the menu, the crossed out phone above the seconds, no thin circle on the dial. The new default of the top arc changes the face of everybody who never chose one.

Both apps: outlined icons, and four new values to choose: UV index, wind with an arrow, high and low temperature, weekly bike distance.

Simulator: unit tests passed on fr965, fr70, fr265s and fenix7s in both apps (new: `fewerFieldsMoveUp`, `widestValuesFit`, `highAndLowAreShort`). Viewed with every icon, 4, 3, 2 and 1 fields, a low battery and always-on on fr965, fr265s and fenix7s, Pilot on fr965. On Tristan's fr965 with test builds (2027-01-01): "Customize" opens, the four new values arrive, the arrow of the wind points the right way; times in `performance.md`. 24 hours of always-on simulated on the fr965 at the brightest (As awake in yellow, Bright, all data, full arcs): no burn-in, peak 6.64 % of the allowed 10 % (7.36 in 1.7.0). Pilot was not simulated again, only its icons changed there, to thin lines. Packages for all 46 watches built without warnings, no crash reports from the store for 1.10.1.

The unit tests. `rafiki coverage` (0.4.4, on copies, fr965 and fenix7s) showed that the unit tests reach nearly all of the drawing and almost nothing in `Settings.mc` (4 of 26 functions). The new unit test `settingsOpen` builds the menus and lists, reads the name of every choice and goes once through every preview. Not covered: storing a choice, taps, and opening Garmin's apps. Simulator: unit tests passed on fr965, fr70 and fenix7 in both apps. With an error planted (a function the fr70 lacks in the preview, a preview that keeps the tried look) only the new test fails.

## 1.10.1

Submitted 2026-12-31, both apps.

Both apps: always-on is also drawn when the watch dims its screen without `onEnterSleep()` (`followScreen()`, asks `System.getDisplayMode()` at every redraw, all 32 AMOLED watches have it, MIP does not need it). Reported by others on Venu 4, Venu X1, fenix E and epix Pro, for example when the face comes back from a notification: the bright face then trips the burn-in protection, and always-on stays off until the face is started again. Never seen on Tristan's fr965. New unit test `missedSleepIsNoticed`. Simulator: unit tests passed on fr965, fr70 and fenix7 in both apps, and the new one fails without the fix. On Tristan's fr965 the question takes less than 0.04 ms (6 to 8 ms for 200, five runs), the faces themselves have not run there with it.

Packages for all 46 watches built, unit tests passed again on fr965, fr70 and fenix7 in both apps with the version set. `era` showed no crash reports for 1.10.0 of either app before that.

One repository for both apps, Pilot came in with its history. Shared files are in `shared` once instead of copied, `tools/watch.py` and the other tools take the app as a name. Nothing changed in the code of the faces.

GitHub lints the code at every push (`.github/workflows/lint.yml`). It had one finding, the nine parameters of `drawHand()` in Pilot, which stay.

`tools/watch.py check` compares the code with what each of the 46 watches has, before every build, package and test. Tried on 1.7.0, it finds the two crashes fixed in 1.7.1, on the same watches, and `COMPLICATION_TYPE_SLEEP_SCORE` on the 26 without it. Nothing in the code of today.

Checked against 1.10.0 from the two repositories: every program in TimeFirst's packages is the same to the byte, Pilot's have the same bytes in another order, because the compiler reads the files in another order. Simulator: unit tests passed on fr965, fr70 and fenix7 in both apps, all captures of `tools/pictures.py` for Pilot's animation and all still pictures are the same (fr965), times as in 1.10.0. The GIFs get another color table in every run, so they differ even without a change. Not on a watch.

## 1.10.0

Submitted 2026-12-31, both apps.

Both apps: the next sunrise or sunset and daylight are right when the sun sets after midnight (`sunEvent()`), as in a northern summer. New unit tests `sunsetCanBeAfterMidnight` and `oddDataDraws`. Simulator: unit tests passed on fr965, fr70 and fenix7 in both apps. On Tristan's fr965 only timed.

Pilot: solid hour marks in the color of the numerals, bars at the quarters and squares between them, awake and in the whole dial of always-on (Tristan, as on a classic pilot's watch). The numerals are drawn in code with round ends instead of Roboto. On AMOLED date and values are light gray and the gray icons darker, MIP and always-on are unchanged. Simulator: unit tests passed on fr965, fr70 and fenix7, viewed on fr965 (also with colored icons and asleep with the whole dial), fr265s and fenix7. The first redraw takes 87 instead of 77 ms there (median, fr965, simulator), the others are unchanged. On Tristan's fr965 all times are as in 1.8.0, see `performance.md`, and "Customize" opens with the new dial (test build, 2026-12-31), not worn yet. 24 hours simulated on the fr965 with the whole dial, Bright, As awake, yellow, full ring and triangle and the time zone marker: no burn-in, peak 5.91 % of the allowed 10 % (5.63 in 1.9.0). The store pictures are made again.

Both apps: store text and first store picture say that the settings are on the watch and not in the phone app, because users look there first. In the store since 2026-12-31. The READMEs have features, settings and technical rules apart.

## 1.9.0

1.9.0 (submitted 2026-12-31, both apps): grouped settings (Tristan, 2026-12-31), 6 entries instead of 14 in TimeFirst and 7 instead of 16 in Pilot, see the decisions and "How it works". No stored number has changed. TimeFirst lost the outlined digits, a stored 1 reads as the default. Icons and seconds (Pilot: icons and sun dot) are switches now, "Lume" is called "Green" in the menu. Simulator: unit tests passed on fr965, fenix7 and fr70 in both apps, clicked through on fr965 (both apps) and fr265s (TimeFirst), viewed on fenix7 (TimeFirst). Not on a watch, packages for all 46 watches built. `era` showed no crash reports for either app before that (latest store version only). New store pictures only for Pilot, TimeFirst looks the same.

## 1.8.0

1.8.0 (submitted 2026-12-31, both apps): matte dial (Tristan, 2026-12-31, chosen from pictures of the gradient, two mattes and black, both apps). One dark gray (`DIAL`, 0x101010) instead of the gradient, MIP and always-on stay black. First start on Tristan's fr965, 1.7.1 to now, `tools/bench.py prg`: TimeFirst 665 to 143 ms, Pilot 761 to 285, all else the same (`docs/performance.md`). TimeFirst needs only one picture now. Unit tests passed on fr965 and fenix7, viewed in the simulator on fr965, fr265s and fenix7. Tristan saw both on the watch in the benchmark and liked them. Packages for all 46 watches built, new store pictures. Burn-in not run again, always-on is unchanged.

## 1.7.1

1.7.1 (submitted 2026-12-31, both apps): faster on the watch, the same look, two crashes fixed. Both pictures are in 16 bit (`ALPHA_BLENDING_PARTIAL`) and stay while the face is hidden, device settings and activity data are read once per wake-up, Pilot computes the places of its data and its turned hands only when something changed.

- Tristan's fr965, `tools/bench.py prg`, 1.7.0 to now, TimeFirst and Pilot: coming back 786 to 44 ms and 865 to 80, waking up 70 to 41 and 110 to 60 (within the same minute, a new one costs Pilot more), a new minute 40 to 33 and 75 to 61, always-on with all data 82 to 54 and 109 to 79, a redraw 19 to 18 and 24 to 21. Fixed values, without Garmin's complications and the stored settings. The settings open there in test builds of both (Tristan). Pilot was changed once more after that, see the next line but one.
- Simulator: the scenes of `tools/pictures.py`, also after hiding the face, the same to the pixel as in 1.7.0 with 32 bit pictures (fr965, fr265s, fenix7). 16 bit rounds the colors by up to 11 of 255, as the display does. Unit tests passed on fr965, fr165 and fenix7, packages for all 46 watches built. Burn-in not run again.
- Tried and dropped: a finished picture with Pilot's hands below the sweeping second hand. On the watch a step took 22.5 instead of about 21 ms and a new second 64.
- The crashes, seen in the simulator with 1.7.0: Pilot on the Forerunner 165, 165 Music and 70 at the first redraw (`setFill` does not exist there; the call is in the code since the first version), and both apps on the Forerunner 70 and vivoactive 6 with floors as an arc (`floorsClimbed`).

## 1.7.0

1.7.0 (submitted 2026-12-31, both apps): second time zone, from the first store feedback. The field "UTC time" is now "Second time zone" and shows UTC (default, so nobody's face changes) or one of 22 cities; Pilot can also mark it on the dial. Simulator: unit tests passed on fr965 and fenix7, all zones equal to the Mac's time zone data for January and July 2026, viewed on fr965, fr265s and fenix7. Not on a watch, packages for all 46 watches built, `tools/pictures.py` adapted but not run.

Also in 1.7.0: "Always-on color" (Lume, As awake; Tristan, 2026-12-31). Lume is the default and the same to the byte as in 1.6.1 (fr965, date and time only). 24 hours simulated on the fr965 with As awake in yellow, Bright, all data, full arcs and 12840 steps: no burn-in, peak 7.36 % of the allowed 10 %. Viewed on the fr965 only.

## 1.6.1

1.6.1 (submitted 2026-12-30, both apps): Bright raises only time and date, as far as they go (`GLOW` and `WHITE`), the rest stays as in Normal (Tristan, 2026-12-30: only time and date have to be brighter). `glow()` is the color of the time. 24 hours simulated on the fr965 with full arcs and 12840 steps: no burn-in, peak 7.15 % of the allowed 10 %. Unit tests passed, viewed on the fr965 only, not on a watch.

## 1.6.0

1.6.0 (submitted 2026-12-30, both apps): "Always-on brightness" (Normal, Bright; Tristan, 2026-12-30). `glow()` in `DataFace.mc` multiplies every always-on color by 1.37, that is twice the light (replaced since, see above). Computed from simulator captures on the fr965, Normal to Bright: time and date 1.7 to 3.3 % of full white, all data 2.8 to 5.6, at most 6.1 with full arcs and wide digits. 24 hours simulated on the fr965, Bright with all data: no burn-in, peak 5.93 % of the allowed 10 % (`tools/burnin.sh`). Packages for all 46 watches without warnings, unit tests passed, the settings open in the simulator. Viewed on the fr965 only. Not on a watch.

## 1.5.0

1.5.0 (submitted 2026-12-30, both apps): the settings open again (see Known facts), the two right fields are mirrored with their icons on the outside (Tristan, chosen from four drawings). Simulator: packages for all 46 watches strict without warnings, unit tests passed, viewed on fr965, fr265s, fenix7 and fenix7s. Not run: the other sizes (466, 416, 390), burn-in, random states and timing (stopped, too long).

## 1.4.1

1.4.1 (submitted 2026-12-30, TimeFirst only): no window any more, two equal arcs, smaller seconds. Simulator only: 13 looks viewed on fr965, 40 random states the same to the pixel as drawn fresh on fr965, fr265s and fenix7, redraws about as long as in 1.4.0, 6 unit tests passed. Burn-in was not run again: all data in always-on had 3.9 of the allowed 10 % in 1.4.0 and only the arcs changed. Accents have 5.1 (orange) to 12.3 (yellow) contrast on the lightest gray of the dial.

## 1.4.0

1.4.0 (submitted 2026-12-30): new look, "Window and glow", see the decisions below. The gray dial moved into the shared `DataFace.mc`. Simulator only, not on a watch: viewed on fr965 (all colors, other fields, everything empty, one-digit hour, low battery, all three kinds of always-on, preview), fr265s and fenix7. After 40 random times and battery levels the face is the same to the pixel as drawn fresh, on all three. Redraws take as long as in 1.3.0 (both measured one after the other on the fr965, the Mac was busy: about 65 ms, 75 with a new minute, 90 with a changed arc, so the 24, 39 and 51 ms below need a quiet Mac). About 38 of 123.8 kB, 50 with the preview. All data in always-on: 24 hours simulated on the fr965 without burn-in, luminance 3.7 to 3.9 % of the allowed 10 %. Computed from screenshots at 10:08: always-on lights 1.8 % of full white, 2.9 % with all data (2.4 and 3.4 % in 1.3.0), awake in yellow 17.8 % (18.1), all measured with one script; the older awake numbers below come from another one.

## 1.3.0

1.3.0 (submitted 2026-12-29): always-on can show all data on AMOLED (`ALWAYS_ON` 2, off by default). Simulated 24 hours of burn-in on the fr965: no burn-in, peak luminance 4.88 % of the allowed 10 %. Computed from screenshots at 10:08: 3.4 % of full white instead of 2.3 %, so about 45 % more light. Drawing takes about 28 ms once a minute (11 ms with time and date only). Builds strict without warnings for all 46 watches. Viewed on fr965 (with a low battery too), fr265s and fenix9pro51mm; the menu also on fenix7, which does not offer it. The looks from before (awake, and time and date only with a low battery) are the same to the pixel as in 1.2.0 on the fr965. Not on a watch.

## 1.2.0

1.2.0 (submitted 2026-12-29): fields for sleep score, week and UTC, date in the watch's language, seconds can be off, symbol when the phone is out of reach, 14 MIP watches. Builds strict without warnings for all 46 watches, viewed in the simulator on fr965, fr265s, fenix847mm, fenix7, fenix7s and enduro3, not on a watch. Nobody here has a MIP watch: readability in the sun and battery there are unknown. Redraw 24 ms as before, about 36 kB on the face and 48 with the preview.

In the same version data, icons and settings moved into files that both apps share, and `tools/watch.py` replaced the loose scripts. Screenshots of the AMOLED faces before and after are the same to the pixel (both apps, awake and asleep, fr965 and fr265s).

## 1.1.0

Version 1.1.0 (arcs can be None; 0.1.0 was the beta) builds strict without errors (warnings only for the launcher icon, which is scaled from 65 to 60 or 54 px for some watches) and was checked in the fr965 simulator on 2026-12-27 (settings, fields, arcs, always-on). Both apps build for all 32 watches. On the same day they were viewed in the simulator on every 454 px watch and, for the other sizes, on fenix 9 Pro 51 mm (466), Forerunner 265 and fenix 8 43 mm (416), Forerunner 165 (390) and 265S (360), TimeFirst also on Venu 4 41 mm. Always-on was viewed on every size, press and hold gives the same result for 15 points on every size. A redraw takes about as long on the fr265 as on the fr965. Both betas run on Tristan's fr965 since 2026-12-28 (Tristan), without results so far; no other watch was tried.

## Older simulator numbers

Simulator numbers:

- Memory: about 33 of 123.8 kB on the face, about 43 with the settings preview open.
- A redraw takes about 24 ms, 39 ms with a new minute, 51 ms when an arc has changed (37, 36 and 141 ms before 2026-12-28). Simulator time without the profiler, not watch time.
- Light awake: 11.0 % of full white with the gradient, 10.6 % without, 11.4 % before with colored icons and full arcs.
- Always-on: 24 h burn-in simulation without a warning, peak luminance 4.4 % (run with the German date, which is slightly shorter). Dimmed and made smaller after that run: at 10:08 it lights 7.6 % of the round screen instead of 9.1 %, with 38 % less light (computed from screenshots). All of this with blue: yellow gives about 23 % more light awake and 22 % more in always-on (computed from screenshots, 2026-12-28), still far below the 10 % limit.

## TimeFirst Pilot, notes from its own repository

Pilot had a repository of its own up to 1.10.0. These notes were in its `CLAUDE.md`, "below" means there.

1.10.0 (submitted 2026-12-31): new dial, see the decisions below and the entry of that version.

1.9.0 (submitted 2026-12-31): grouped settings, 7 entries instead of 16, see the entry of that version.

Also in 1.9.0: stronger marks in always-on (AMOLED), see the decisions below. Light at 10:08 in green, computed from simulator captures on the fr965, before to now: hands only 0.7 to 1.0 % of full white (Bright 2.0 to 3.1), whole dial 2.1 to 2.3 (Bright 3.6 to 3.7). 24 hours simulated on the fr965 with the whole dial, Bright, As awake, yellow, full ring and triangle and the time zone marker: no burn-in, peak 5.63 % of the allowed 10 %. Unit tests passed on fr965 and fr70, viewed on fr965 and fr265s. Not worn on a watch, new store pictures made.

And the triangle shows its value in always-on with the hands only, read once a minute. Measured on Tristan's fr965 (means of 30 redraws, one run): always-on with the hands takes 27.9 ms with the full triangle, 28.8 with the battery in it, 32.1 with steps. That is 1 to 6 s more a day. All other redraws the same within 3 ms. Unit tests passed on fr965, fr70 and fenix7, viewed on fr965 (battery at 50 and 15 %, None) and fr265s (50 %).

1.8.0 (submitted 2026-12-31): matte dial, the first start on the fr965 takes 285 instead of 761 ms, see the entry of that version.

1.7.1 (submitted 2026-12-31): faster on the watch, the same look, no crash any more on the Forerunner 165, 165 Music and 70 (simulator), see the entry of that version.

1.7.0 (submitted 2026-12-31): second time zone as a field and as a white triangle on the minute ring, asked for by a user (see the entry of that version). Unit tests passed on fr965 and fenix7, viewed in the simulator on fr965 (also at 12, on an hour mark and with the whole dial in always-on), fr265s and fenix7. Not on a watch.

Also in 1.7.0: "Always-on color" (Lume, As awake; see the entry of that version). As awake shows hands, marks and numerals in `LUME`. Lume is the same to the byte as in 1.6.1 (fr965, hands only). 24 hours simulated on the fr965 with As awake, Bright, whole dial, full ring and triangle and the time zone marker: no burn-in, peak 5.28 % of the allowed 10 %. Viewed on the fr965 only.

1.6.1 (submitted 2026-12-30): Bright raises only the hands and the date, as far as they go; on the whole dial the date is drawn once more past the tint. 24 hours simulated on the fr965 with a full ring and triangle: no burn-in, peak 4.91 % of the allowed 10 %. Unit tests passed, viewed on the fr965 only, not on a watch.

1.6.0 (submitted 2026-12-30): "Always-on brightness" (Normal, Bright; see the entry of that version). Computed from simulator captures on the fr965, Normal to Bright: hands 0.7 to 1.4 % of full white, whole dial 2.1 to 4.1, at most 4.2. 24 hours simulated on the fr965, Bright with the whole dial: no burn-in, peak 5.22 % of the allowed 10 %. Packages for all 46 watches without errors, unit tests passed. Not on a watch.

1.5.0 (submitted 2026-12-30): the settings open again (see the entry of that version), always-on like a real watch in the dark (Tristan, chosen from drawings): solid hands glow only at a thin outline and their paint, the hour marks of the whole dial are outlines, one is left out where the sun dot would cut it. Light at 10:08, computed from screenshots: 0.71 % of full white with the hands only (1.18 before), 2.15 % with the whole dial (1.94). Simulator: packages for all 46 watches strict without warnings, unit tests passed, viewed on fr965, fr265s, fenix7 and fenix7s. Not run: the other sizes (466, 416, 390), burn-in, random states and timing (stopped, too long).

1.4.0 (submitted 2026-12-30): new look (Tristan chose it from drawings, "Lume and glow", and kept it after seeing it built): on AMOLED a dark gray dial with a sloped ring, raised hour marks, steel hands lit from above with luminous paint and shadows, pale green numerals and triangle, a second hand with a counterweight. Always-on glows green, the data stays gray. MIP keeps the black dial and white numerals and gets the lit hands and raised marks. Simulator only, not on a watch: viewed on fr965 (10:08, 3:15, 6:30, 12:00, 16:45, see-through hands, low battery, both kinds of always-on, preview), fr265s and fenix7; strict builds without warnings for all 46 watches. About 48 of 123.8 kB, 67 with the preview. The surface takes about 120 ms once at the start, a redraw about 30 ms (27 before, both with the sweeping hand and the same script). With the whole dial in always-on, falling asleep and waking up take about 90 ms, because the face changes its colors; with the hands only nothing changes. The whole glowing dial lights 1.9 % of full white at 10:08. 24 hours simulated with the whole dial on the fr965: no burn-in, luminance 3.7 to 3.8 % of the allowed 10 %.

1.3.0 (submitted 2026-12-29): always-on can show the whole dial on AMOLED (`ALWAYS_ON` 1, off by default). Simulated 24 hours of burn-in on the fr965: no burn-in, peak luminance 4.07 % of the allowed 10 %. Computed from screenshots at 10:08: 2.0 % of full white instead of 1.2 %, so about 70 % more light. Drawing takes about 15 ms once a minute (10 ms with the hands only). Builds strict without warnings for all 46 watches. Viewed on fr965 (with a low battery too), fr265s and fenix9pro51mm; the menu also on fenix7, which does not offer it. The looks from before (awake, and the hands only in always-on) are the same to the pixel as in 1.2.0 on the fr965. Not on a watch.

1.2.0 (submitted 2026-12-29): the triangle shows a value of choice, fields for digital time, UTC, week and sleep score, weekday in the watch's language, symbol when the phone is out of reach, 14 MIP watches. Builds strict without warnings for all 46 watches, viewed in the simulator on fr965, fr265s, fenix847mm, fenix7, fenix7s and enduro3, not on a watch. Drawing takes as long as before, about 44 kB on the face.

1.1.0 (ring and sun dot can be off, hands can cover the data, viewed in the simulator on 2026-12-29 on fr965 and fr265s; 0.1.0 was the beta) builds strict without warnings and was checked in the simulator on 2026-12-27: several times of day, always-on, press and hold on the three fields, settings menu. The beta runs on Tristan's fr965 since 2026-12-28 (Tristan), without results so far. About 40 of 123.8 kB; in the simulator (2026-12-28, without the profiler) a redraw takes about 11 ms and a wake-up 16 to 18 ms, with new data too (13 and 98 ms before).

1.0.0 was submitted to the store on 2026-12-28 and approved the same day, 1.1.0, 1.2.0 and 1.3.0 on 2026-12-29, 1.4.0 on 2026-12-30.
