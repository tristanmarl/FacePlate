# TimeFirst

**[Get TimeFirst in the Connect IQ Store](https://apps.garmin.com/apps/4403927e-a1c0-4e17-82db-af7fac582542)**, free. Prefer hands? TimeFirst Pilot is the analog version: [GitHub](https://github.com/tristanmarl/TimeFirst-Pilot), [Connect IQ Store](https://apps.garmin.com/apps/d36d8b24-5ac0-4bb8-b1a5-460f82a2c362).

<p align="center"><img src="docs/store/screen-01-time-first.jpg" width="480" alt="TimeFirst: large time in the center, date above, battery and steps as arcs, four fields"></p>

<p align="center">
  <img src="docs/store/screen-02-your-data.jpg" width="32%" alt="Four fields and two arcs, or just time and date">
  <img src="docs/store/screen-03-colors.jpg" width="32%" alt="Eight colors: blue, green, lime, yellow, orange, pink, violet, silver">
  <img src="docs/store/screen-04-always-on.jpg" width="32%" alt="Always-on with time and date or with all data">
</p>

Watch face for Garmin watches with a round AMOLED or MIP display, such as the Forerunner 965 and 265 or the fēnix 7 and 8. Time and date first, then two configurable arcs and four configurable fields. Default: battery (top arc), steps toward the daily goal (bottom arc), weather, next sunrise or sunset, heart rate, active calories. Below 20 % the battery always shows.

## Features

- **Arcs:** each shows Body Battery, sleep score, battery, stress, steps, floors, intensity minutes (toward Garmin's goals), daylight (from sunrise to sunset) or none, with its icon and exact value next to it. Daylight shows the next sunrise or sunset. The segments have the accent color and get lighter toward the full end.
- **Fields:** each shows one of Garmin's values, the chance of rain, the ISO week, the second time zone or none, with an icon. Steps from 10000 are shortened in a field (12.8k) and exact next to an arc.
- **Sleep score:** only offered on watches that have it for watch faces (API 6.0.2, not the Forerunner 965 or 265).
- **Second time zone:** UTC (the default) or one of 22 cities, with daylight saving. The list of cities opens when a field is set to "Second time zone", all fields share one city.
- **Press and hold** on a field or an arc opens Garmin's app for it, on the date the calendar.
- **Phone out of reach:** a crossed out phone appears left of the time.
- **Always-on (AMOLED):** time and date, or all data. The time glows green like lume, or keeps the colors of the awake face (the accent for the minutes). Everything moves one pixel a minute within 4 px of the center (burn-in protection).
- **Units:** 12/24 hours, °C/°F, meters/feet and km/miles follow the watch settings.
- **Language:** menu and field names are in English. The date can follow the watch language, except for Arabic, Chinese, Hebrew, Japanese, Korean, Thai and Vietnamese.

## Settings

On the watch only: watch face list > TimeFirst > Customize.

- What can be set: the four fields and two arcs (under "Data"), the color, the icons (colored or gray), the seconds (on or off), always-on with its color and brightness, the city of the second time zone, and the language of the date.
- Looks are previewed on the face: up and down or the arrows to try, START or a tap elsewhere to keep, BACK to cancel.
- "Date language" is only there if the watch has another language than English that the face can write.

## Watches

Round watches with Connect IQ 5.2 or newer. AMOLED:

- Forerunner 70, 165, 170, 265, 265S, 570, 965, 970
- fēnix 8 AMOLED, 8 Pro, 9, 9 Pro and E, tactix 8 AMOLED, quatix 8 and 8 Pro (AMOLED)
- epix (Gen 2), epix Pro, tactix 7 AMOLED, quatix 7 Sapphire and 7 Pro, MARQ (Gen 2)
- Venu 4, vívoactive 6
- D2 Mach 1, Mach 1 Pro, Mach 2, Mach 2 Pro, Air X15

MIP (64 colors, always visible):

- fēnix 7, 7S, 7X and their Pro models
- fēnix 8 Solar, fēnix 9 Pro Solar
- Enduro 2 and 3, tactix 7, tactix 8 Solar, quatix 7 and 7X Solar
- Forerunner 955

There the colors are the closest of the 64, without gradients and shades, and the face stays complete while the watch sleeps, only without seconds, with new data every minute. Not the older or smaller ones without Connect IQ 5.2 or without scalable fonts, such as fēnix 6, Forerunner 245, 255, 945 and Instinct.

Worn on a Forerunner 965. The other watches are checked in the simulator only.

## Technical rules

- Only the Connect IQ SDK: no images except the mandatory launcher icon, no bundled fonts, no background service, no timers, no network. There is no `settings.xml` on purpose.
- Data is read once per wake-up; only the heart rate is read on every redraw. A field with the second time zone is also written again then, from the clock and the zone's offset read at wake-up. Always-on draws only date and time and reads no other data, unless it is set to all data: then, and always on MIP displays, everything is updated once a minute.
- Fields are Garmin's native complications (`FIELDS` in `TimeFirstApp.mc`) and a few own ones; values come from the SDK, the menu names from `NAMES`, and each icon is drawn in `drawIcon`.
- One layout in the pixels of a 454 x 454 display. For other sizes `source-scaled/Canvas.mc` scales every drawing call and tap, `source-full/Canvas.mc` leaves 454 x 454 as it is. `source-mip/Look.mc` picks the closest of the 64 colors, `source-amoled/Look.mc` keeps them.
- `source/DataFace.mc`, `source/Settings.mc`, `source/SharedTests.mc`, the `Canvas.mc` and `Look.mc` files, the jungle files and `tools` (without the benchmark, `tools/bench.py` and `tools/Bench.mc`) are the same in [TimeFirst Pilot](https://github.com/tristanmarl/TimeFirst-Pilot). `tools/watch.py` compares them if both folders are next to each other.
- How the code works, on one page: [docs/architecture.md](docs/architecture.md). What changed in each version: [docs/changelog.md](docs/changelog.md).
- How fast both faces are and how much memory they need: [docs/performance.md](docs/performance.md).

## Build

Connect IQ SDK 9.2.0 with its `bin` on `PATH`. `monkey.jungle` sets strict type checking and size optimization.

```sh
mkdir -p bin
KEY="$HOME/.garmin-keys/FacePlateDeveloperKey.der"
# Only if there is none yet. Keep a backup: without this key the published app can never be updated.
[ -e "$KEY" ] || openssl genrsa 4096 | openssl pkcs8 -topk8 -nocrypt -outform DER -out "$KEY"
monkeyc -r -w -f monkey.jungle -d fr965 -o bin/TimeFirst.prg -y "$KEY"
connectiq && monkeydo bin/TimeFirst.prg fr965
monkeyc -e -r -w -f monkey.jungle -o bin/TimeFirst.iq -y "$KEY"             # store package
monkeyc -e -r -w -f monkey.beta.jungle -o bin/TimeFirst-beta.iq -y "$KEY"   # beta package
```

`tools/watch.py` does the same and more: `build` and `package` as above but several at a time, `test` runs the unit tests in the simulator, `show fenix7s` opens the face on any watch, with other settings, a fixed time or another language if you like. Without arguments it lists everything. It is written for a Mac.

To run it on the watch, copy `bin/TimeFirst.prg` to `GARMIN/APPS` over USB. For another watch, build it with its id, for example `-d fenix847mm`; the other ids are in `manifest.xml`, the store packages contain all of them.

The beta has its own app ID (`manifest.beta.xml`); keep its version and permissions the same as in `manifest.xml`. Upload it with "Beta App" checked, it is then visible to your own account only. Text and images for the store are in `docs/store`.

## License

[GNU AGPL v3.0](LICENSE) © 2026 Tristan Marl
