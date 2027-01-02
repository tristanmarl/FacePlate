# TimeFirst and TimeFirst Pilot

[![Lint](https://github.com/tristanmarl/TimeFirst/actions/workflows/lint.yml/badge.svg?branch=main)](https://github.com/tristanmarl/TimeFirst/actions/workflows/lint.yml)
[![License](https://img.shields.io/github/license/tristanmarl/TimeFirst)](LICENSE)

Two watch faces for Garmin watches with a round AMOLED or MIP display, such as the Forerunner 965 and 265 or the fēnix 7 and 8. Both are free, and both put the time first and your data second.

| [TimeFirst](timefirst/README.md) | [TimeFirst Pilot](pilot/README.md) |
| --- | --- |
| <img src="timefirst/docs/store/screen-01-time-first.jpg" width="360" alt="TimeFirst: large time in the center, date above, Body Battery and steps as arcs, a small battery on the left, four fields"> | <img src="pilot/docs/store/screen-02-pilot-look.jpg" width="360" alt="TimeFirst Pilot: the triangle at 12 is the battery, the minute ring the step goal, the amber dot the next sunset"> |
| Large digits, two arcs and four fields | Hands, large numerals and three fields that move out of the way of the hands |
| [Connect IQ Store](https://apps.garmin.com/apps/4403927e-a1c0-4e17-82db-af7fac582542) | [Connect IQ Store](https://apps.garmin.com/apps/d36d8b24-5ac0-4bb8-b1a5-460f82a2c362) |

Questions and problems with either one: [issues](https://github.com/tristanmarl/TimeFirst/issues).

## Watches

Round watches with Connect IQ 5.2 or newer. AMOLED:

- Forerunner 70, 165, 170, 265, 265S, 570, 965, 970
- Instinct 3 AMOLED
- fēnix 8 AMOLED, 8 Pro, 9, 9 Pro and E, tactix 8 AMOLED, quatix 8 and 8 Pro (AMOLED)
- epix (Gen 2), epix Pro, tactix 7 AMOLED, quatix 7 Sapphire and 7 Pro, MARQ (Gen 2)
- Venu 3, 3S and 4, vívoactive 5 and 6
- D2 Mach 1, Mach 1 Pro, Mach 2, Mach 2 Pro, Air X15

MIP (64 colors, always visible):

- fēnix 7, 7S, 7X and their Pro models
- fēnix 8 Solar, fēnix 9 Pro Solar
- Enduro 2 and 3, tactix 7, tactix 8 Solar, quatix 7 and 7X Solar
- Forerunner 255, 255S and their Music models, 955

There the colors are the closest of the 64, without gradients and shades, and the face stays complete while the watch sleeps, only without seconds, with new data every minute. Not the older or smaller ones without Connect IQ 5.2, such as fēnix 6, Forerunner 245 and 945, or with two colors, such as Instinct 3 Solar.

Worn on a Forerunner 965. The other watches are checked in the simulator only.

## Technical rules

- Only the Connect IQ SDK: no images except the mandatory launcher icon, no bundled fonts where the watch has Roboto Condensed, no background service, no network. TimeFirst has no timer, Pilot one, for the sweeping second hand while the watch is awake. There is no `settings.xml` on purpose.
- Data is read once per wake-up; only the heart rate is read on every redraw. A field with the second time zone is also written again then, from the clock and the zone's offset read at wake-up. Always-on draws only date and time and reads no other data, unless it is set to all data: then, and always on MIP displays, everything is updated once a minute.
- Fields are Garmin's native complications (`FIELDS` in each app's main file) and a few own ones; values come from the SDK, the menu names from `NAMES`, and each icon is drawn in `drawIcon`.
- One layout in the pixels of a 454 x 454 display. For other sizes `shared/source-scaled/Canvas.mc` scales every drawing call and tap, `source-full/Canvas.mc` leaves 454 x 454 as it is. `source-mip/Look.mc` picks the closest of the 64 colors, `source-amoled/Look.mc` keeps them.
- `shared` holds what both faces use: data, icons, settings and their tests in `source`, and the `Canvas.mc` and `Look.mc` files. `timefirst` and `pilot` each hold their own layout, manifests, icon, texts and pictures.
- Forerunner 255, Venu 3, vívoactive 5 and Instinct 3 AMOLED have no scalable Roboto Condensed. Their builds carry it as bitmap fonts (`shared/fonts-…`, made by `tools/fonts.swift`), all others ask the watch for it.
- How the code works, on one page: [docs/architecture.md](docs/architecture.md). What changed in each version: [docs/changelog.md](docs/changelog.md).
- How fast both faces are and how much memory they need: [docs/performance.md](docs/performance.md).

## Build

Connect IQ SDK 9.2.0 with its `bin` on `PATH`. The `monkey.jungle` of each app sets strict type checking and size optimization. TimeFirst, for Pilot it is the folder `pilot` and the key `TimeFirstPilotDeveloperKey.der`:

```sh
mkdir -p bin
KEY="$HOME/.garmin-keys/TimeFirstDeveloperKey.der"
# Only if there is none yet. Keep a backup: without this key the published app can never be updated.
[ -e "$KEY" ] || openssl genrsa 4096 | openssl pkcs8 -topk8 -nocrypt -outform DER -out "$KEY"
monkeyc -r -w -f timefirst/monkey.jungle -d fr965 -o bin/TimeFirst.prg -y "$KEY"
connectiq && monkeydo bin/TimeFirst.prg fr965
monkeyc -e -r -w -f timefirst/monkey.jungle -o bin/TimeFirst.iq -y "$KEY"             # store package
monkeyc -e -r -w -f timefirst/monkey.beta.jungle -o bin/TimeFirst-beta.iq -y "$KEY"   # beta package
```

`tools/watch.py` does the same for both apps and more: `build` and `package` as above but several at a time, `check` finds functions that one of the watches does not have, `test` runs the unit tests in the simulator, `show pilot fenix7s` opens a face on any watch, with other settings, a fixed time or another language if you like. Without arguments it lists everything. It is written for a Mac.

To run a face on the watch, copy `bin/TimeFirst.prg` or `bin/TimeFirstPilot.prg` to `GARMIN/APPS` over USB. For another watch, build it with its id, for example `-d fenix847mm`; the other ids are in `manifest.xml`, the store packages contain all of them.

Each beta has its own app ID (`manifest.beta.xml`); keep its version and permissions the same as in `manifest.xml`. Upload it with "Beta App" checked, it is then visible to your own account only. Text and images for the store are in `docs/store` of each app.

Releases are tagged `timefirst-v…` and `pilot-v…`. Up to 1.10.0 TimeFirst's tags are only `v…`, and Pilot had a repository of its own; its history is part of this one.

## License

[GNU AGPL v3.0](LICENSE) © 2026 Tristan Marl

The bitmap fonts in `shared/fonts-…` are made from Roboto Condensed, © Google, [Apache License 2.0](shared/fonts-LICENSE.txt).
