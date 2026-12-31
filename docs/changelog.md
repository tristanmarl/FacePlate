# Changelog

What changed in each version and what was checked, the newest first. These are working notes, moved here unchanged from `CLAUDE.md`: "decisions", "Known facts" and "How it works" are sections there. The texts for users are in [store/listing.md](store/listing.md).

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

Version 1.1.0 (arcs can be None; 0.1.0 was the beta) builds strict without errors (warnings only for the launcher icon, which is scaled from 65 to 60 or 54 px for some watches) and was checked in the fr965 simulator on 2026-12-27 (settings, fields, arcs, always-on). Both apps build for all 32 watches. On the same day they were viewed in the simulator on every 454 px watch and, for the other sizes, on fenix 9 Pro 51 mm (466), Forerunner 265 and fenix 8 43 mm (416), Forerunner 165 (390) and 265S (360), FacePlate also on Venu 4 41 mm. Always-on was viewed on every size, press and hold gives the same result for 15 points on every size. A redraw takes about as long on the fr265 as on the fr965. Both betas run on Tristan's fr965 since 2026-12-28 (Tristan), without results so far; no other watch was tried.

## Older simulator numbers

Simulator numbers:

- Memory: about 33 of 123.8 kB on the face, about 43 with the settings preview open.
- A redraw takes about 24 ms, 39 ms with a new minute, 51 ms when an arc has changed (37, 36 and 141 ms before 2026-12-28). Simulator time without the profiler, not watch time.
- Light awake: 11.0 % of full white with the gradient, 10.6 % without, 11.4 % before with colored icons and full arcs.
- Always-on: 24 h burn-in simulation without a warning, peak luminance 4.4 % (run with the German date, which is slightly shorter). Dimmed and made smaller after that run: at 10:08 it lights 7.6 % of the round screen instead of 9.1 %, with 38 % less light (computed from screenshots). All of this with blue: yellow gives about 23 % more light awake and 22 % more in always-on (computed from screenshots, 2026-12-28), still far below the 10 % limit.
