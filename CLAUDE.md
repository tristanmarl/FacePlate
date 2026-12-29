# CLAUDE.md

TimeFirst Pilot is the analog sibling of TimeFirst (`../FacePlate`, the folders keep the old names): the same watches, toolchain and style. Data, icons, settings, tests and tools are in files that are the same in both repos, `../FacePlate/CLAUDE.md` lists them. **Change one, copy it to the other**, `tools/watch.py` refuses to build while they differ. The rules and known facts there apply here too.

## State

1.3.0 (built 2026-12-29, not submitted): always-on can show the whole dial on AMOLED (`ALWAYS_ON` 1, off by default). Simulated 24 hours of burn-in on the fr965: no burn-in, peak luminance 4.07 % of the allowed 10 %. Computed from screenshots at 10:08: 2.0 % of full white instead of 1.2 %, so about 70 % more light. Drawing takes about 15 ms once a minute (10 ms with the hands only). Builds strict without warnings for all 46 watches. Viewed on fr965 (with a low battery too), fr265s and fenix9pro51mm; the menu also on fenix7, which does not offer it. The looks from before (awake, and the hands only in always-on) are the same to the pixel as in 1.2.0 on the fr965. Not on a watch.

1.2.0 (submitted 2026-12-29): the triangle shows a value of choice, fields for digital time, UTC, week and sleep score, weekday in the watch's language, symbol when the phone is out of reach, 14 MIP watches. Builds strict without warnings for all 46 watches, viewed in the simulator on fr965, fr265s, fenix847mm, fenix7, fenix7s and enduro3, not on a watch. Drawing takes as long as before, about 44 kB on the face.

1.1.0 (ring and sun dot can be off, hands can cover the data, viewed in the simulator on 2026-12-29 on fr965 and fr265s; 0.1.0 was the beta) builds strict without warnings and was checked in the simulator on 2026-12-27: several times of day, always-on, press and hold on the three fields, settings menu. The beta runs on Tristan's fr965 since 2026-12-28 (Tristan), without results so far. About 40 of 123.8 kB; in the simulator (2026-12-28, without the profiler) a redraw takes about 11 ms and a wake-up 16 to 18 ms, with new data too (13 and 98 ms before).

1.0.0 was submitted to the store on 2026-12-28 and approved the same day, 1.1.0 and 1.2.0 on 2026-12-29. Store limits: see `../FacePlate/CLAUDE.md`.

## Decisions by Tristan

- The fields that make way for the hands are the point of this face, next to the clean pilot look (Tristan, 2026-12-28). They come first in the store text and have their own GIF: a simulator capture without hands, plus the hands and the positions `place()` calculates for each minute from 10:08 to 11:08.
- Readability first. Inspired by a pilot's watch: triangle at 12, large numerals, wide hands. No brand name or logo anywhere.
- One value per axis: fields at 12, 9 and 6 (each can be empty), the date at 3. No sub-dials, no second row.
- What the dial can show itself gets no field: battery in the triangle (or another value of the ring, or plain white with None, Tristan, 2026-12-29), one value of choice in the minute ring (steps by default, with the number in the field at 6, so that ring and field explain each other), next sunrise or sunset as a dot. The numbers are available as fields. Ring and dot can be switched off (Tristan, 2026-12-29): without a value the ring is a plain minute track.
- One accent for ring, day and second hand. Icons are gray (`ICON`, default) or colored, a setting. Red marks a battery below 20 %, colored heart and Pulse Ox icons are red too. Hour and minute hand stay white, Tristan finds colored hands awful.
- Black background: a radial gradient was tried, it took several hundred ms to draw (simulator) and 6 % more light.
- Day and date at 3 like a real watch, in the size of the fields and without a window, also in always-on.
- Sweeping second hand, eight steps a second, only while awake. Ticking and off are options, to compare battery use on the watch.
- The triangle is white, red only while it shows a battery below 20 %. Below 20 % the battery value also takes the top field, unless a field shows it already. In always-on the mark at 12 is red then.
- The ring has no icon or number, its color does not say what it shows. No daylight there, the amber dot shows the sun (white merged with the hour marks). With the silver accent the unlit marks are darker.
- The hands lie on top like on a real watch, and the fields and the date move out of their way: 12 and 6 sideways, 9 and 3 up or down, at most once a minute. A value on top of the hand looked wrong to Tristan; hands 20 or 50 % see-through hide the values, and with a see-through frame the hands are too weak.
- The setting "Data under hands" (`HANDS`, "Hands" before 1.1.0) has the alternative Tristan asked for: see-through (80 %, the frame stays), nothing moves, the frame may cover digits. Since 2026-12-29 also "Covered" (Tristan): solid hands, nothing moves, like on a real watch, in always-on too. The minute hand is narrower than the letters are high, so at a quarter past the upper edge of the date peeks out.
- The hands are the brightest thing on the face.
- Always-on uses the shape of the active hands, dimmed (`DIM`), so waking up only makes them brighter. No numerals and no triangle there, a longer mark shows 12 (Tristan tried the triangle twice and dropped it). Since 1.3.0 the whole dial is an option (Tristan, 2026-12-29).

## How it works

- MIP: asleep the whole face stays, without the second hand and with new data every minute. See-through hands work there too, the blade is gray.
- `ICON_WIDTHS` follows the order of `FIELDS`, so every icon has the same gap to its value.
- Settings: 0 to 2 are the fields, 3 the accent, 4 the second hand, 5 the ring (`EMPTY` for none), 6 the hands (0 the data moves, 1 see-through, 2 cover the data), 7 the icons, 8 the sun dot (0 off, 1 on; chosen from a list, because the name in the preview may cover the dot), 9 the language of the weekday (0 English, 1 the watch's), 10 the triangle (from `RINGS`), 11 always-on (0 hands, 1 whole dial).
- `RINGS` lists what the ring and the triangle can show, `percentOf()` returns percent. The fields are set in `load()`, so the low battery value goes away after charging. `shownField()` has that rule for drawing and for press and hold.
- Values from 10000 are short, 12840 is 12.8k, rounded down (`shorten()`). TimeFirst does the same in its fields and shows the exact steps next to an arc.
- `SPOTS` has the centers of all data for drawing and for press and hold (`typeAt()`, has a unit test), `shifts` how far each has moved, so press and hold follows. The date opens the calendar.
- The menu shows the current choice below each setting (`choiceName()`).
- A look is chosen on the face itself: `PreviewView` draws a `FaceView`, because a watch face cannot be pushed, and `setting()` returns the tried value meanwhile. A tap on the arrows tries the next one (`onTap`, `onSelect` does not tell where a tap was), START or a tap elsewhere stores it, BACK does not. Data is chosen from a list.
- The menu order is in `getSettingsView()`: looks first, then the data as on the face, rarely used things last. What is stored and what may change: see `../FacePlate/CLAUDE.md`. Both apps use the same order and names.
- `setFill` would also make the name in the preview see-through, so it is drawn with lines only.
- The digital time is the only field without an icon, it explains itself.
- The triangle fills by area, not by height, hence the square root. It is drawn on its own (`_shownTriangle`), a new value does not redraw the dial.
- `freeShift()`: each hand blocks a stretch along the field's way (the minute hand for the whole minute); the shortest shift outside both that stays in `BANDS` wins. If there is none, `place()` tries it without the icon, then the field stays in the middle under the hand. All 720 minutes were checked with the real code: 164 is never covered at 12 and 6 and 1 % at 9; 12.8k is covered 1 to 2 % (without its icon 14 % at 12, 13 % at 6, 1 % at 9), the date 2 %.
- `BANDS` must stay free of numerals, marks and the sun, and hold every icon and value: a band is cleared when its field changes or moves. It is cleared 5 pixels further down, rain and snow need that.
- `setFill` overrides `setColor` for all later fills and has no reset, so the hands come last and only see-through hands use it (`fillColor`). `setColor` ignores alpha. `0xFFFFFFFF` is `COLOR_TRANSPARENT` (-1), not white, hence `LIGHT`.
- To check on the watch with see-through hands: icons and triangle keep their colors while awake for several seconds. If they turn black, `setFill` survives between frames there.
- `_face` is an off-screen bitmap with everything but the hands. `updateFace()` draws only what is new, after `load()`, with a new minute or a new heart rate: the changed ring marks (`_shownLit`), the triangle, the changed fields and the date (`_shownSpots`), and all of it only with another color or sunset or when the phone comes or goes (`_shown`). **Anything new on `_face` must go into one of these**, or it stays old. Drawing all takes 81 ms, half of it for the 48 marks (almost 1 ms for each line, whatever its color).
- Of the 11 ms of a redraw, 7 are the bitmap, 2.4 the two hands, 0.8 the second hand. Turning the hands' points takes 0.2 ms, keeping them is not worth it.
- To check a change of `updateFace()`: draw a few hundred random fields, times and ring values, then empty fields, and compare with a fresh face. Nothing may be left (done on 2026-12-29 for fr965, fr265s, fenix7, fenix7s and enduro3 with 160 to 240 random states: not one pixel differed). The heart rate has at most three digits, `place()` counts on it.
- The whole dial in always-on is `_face` drawn with `:tintColor` (45 % of every color) and shifted with the hands, after the same `load()` and `updateFace()` as on MIP. No black veil with `setFill`: it would stay for the hands.
- Always-on with the hands lights 5.7 % of the round screen at 10:08. It draws once a minute (about 8 ms), so its cost is light, not computing. Linear light at 10:08, computed from simulator screenshots: former outlines 1.28 % of full white, slim filled hands 0.94 %, dimmed active hands (chosen, with the longer mark at 12) 1.13 %, active hands at full brightness 2.80 %.
- `_timer` runs only for the sweeping hand, between `onShow`/`onExitSleep` and `onHide`/`onEnterSleep`. A timer left running would drain the battery in always-on.
- Drawing time per second awake in the simulator: no second hand or ticking about 11 ms (1 redraw), sweeping about 98 ms (9 redraws, 118 before 2026-12-28). Always-on is the same for all three. Battery use has not been measured.
