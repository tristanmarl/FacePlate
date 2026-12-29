# TimeFirst

**[Get TimeFirst in the Connect IQ Store](https://apps.garmin.com/apps/4403927e-a1c0-4e17-82db-af7fac582542)**, free. Prefer hands? TimeFirst Pilot is the analog version: [GitHub](https://github.com/tristanmarl/TimeFirst-Pilot), [Connect IQ Store](https://apps.garmin.com/apps/d36d8b24-5ac0-4bb8-b1a5-460f82a2c362).

<p align="center"><img src="docs/store/screen-01-time-first.jpg" width="480" alt="TimeFirst: large time in the center, date above, battery and steps as arcs, four fields"></p>

<p align="center">
  <img src="docs/store/screen-02-your-data.jpg" width="32%" alt="Four fields and two arcs, or just time and date">
  <img src="docs/store/screen-03-colors.jpg" width="32%" alt="Eight colors: blue, green, lime, yellow, orange, pink, violet, silver">
  <img src="docs/store/screen-04-always-on.jpg" width="32%" alt="Always-on with filled or outlined digits">
</p>

Watch face for Garmin watches with a round AMOLED display, such as the Forerunner 965 and 265 or the fēnix 8. Time and date first, then two configurable arcs and four configurable fields. Default: battery (top arc), steps toward the daily goal (bottom arc), weather, next sunrise or sunset, heart rate, active calories. Below 20 % the battery always shows.

## Watches

Round AMOLED watches with Connect IQ 5.2 or newer:

- Forerunner 70, 165, 170, 265, 265S, 570, 965, 970
- fēnix 8 AMOLED, 8 Pro, 9, 9 Pro and E, tactix 8 AMOLED, quatix 8 and 8 Pro (AMOLED)
- epix (Gen 2), epix Pro, tactix 7 AMOLED, quatix 7 Sapphire and 7 Pro, MARQ (Gen 2)
- Venu 4, vívoactive 6
- D2 Mach 1, Mach 1 Pro, Mach 2, Mach 2 Pro, Air X15

Not the Solar and other 64-color models: they would need their own colors and always-on.

Worn on a Forerunner 965. The other watches are checked in the simulator only.

## Rules

- Only the Connect IQ SDK: no images except the mandatory launcher icon, no bundled fonts, no background service, no timers, no network.
- Data is read once per wake-up; only the heart rate is read on every redraw. Always-on draws only date and time and reads no other data.
- The four fields, the two arcs, the color, the icons (gray or colored) and the always-on digits (filled or outlined) are set on the watch only: watch face list > TimeFirst > Customize. There is no `settings.xml` on purpose. Looks are previewed on the face: up and down or the arrows to try, START or a tap elsewhere to keep, BACK to cancel.
- English only, whatever the watch language is: menu, field names, date.
- Fields are Garmin's native complications (`FIELDS` in `TimeFirstApp.mc`), the chance of rain or none; values come from the SDK, the menu names from `NAMES`, and each field has an icon drawn in `drawIcon`.
- An arc can show Body Battery, battery, stress, steps, floors, intensity minutes (toward Garmin's goals), daylight (from sunrise to sunset) or none. It is made of segments in the accent color, lighter toward the full end. Its icon and exact value stand next to it; daylight shows the next sunrise or sunset.
- Press and hold on a field or an arc opens Garmin's app for it, on the date the calendar.
- Steps from 10000 are shortened in a field (12.8k) and exact next to an arc.
- 12/24 hours, °C/°F, meters/feet and km/miles follow the watch settings.
- Always-on moves one pixel a minute through a loop within 4 px of the center (burn-in protection). The active view lasts about ten seconds and stays put.
- One layout in the pixels of a 454 x 454 display. For other sizes `source-scaled/Canvas.mc` scales every drawing call and tap, `source-full/Canvas.mc` leaves 454 x 454 as it is.

## Build

Connect IQ SDK 9.2.0 with its `bin` on `PATH`. `monkey.jungle` sets strict type checking and size optimization.

```sh
mkdir -p bin
KEY="$HOME/.garmin-keys/FacePlateDeveloperKey.der"
# Only if there is none yet. Keep a backup: without this key the published app can never be updated.
[ -e "$KEY" ] || openssl genrsa 4096 | openssl pkcs8 -topk8 -nocrypt -outform DER -out "$KEY"
monkeyc -f monkey.jungle -d fr965 -o bin/TimeFirst.prg -y "$KEY"
connectiq && monkeydo bin/TimeFirst.prg fr965
monkeyc -e -r -w -f monkey.jungle -o bin/TimeFirst.iq -y "$KEY"             # store package
monkeyc -e -r -w -f monkey.beta.jungle -o bin/TimeFirst-beta.iq -y "$KEY"   # beta package
```

To run it on the watch, copy `bin/TimeFirst.prg` to `GARMIN/APPS` over USB. For another watch, build it with its id, for example `-d fenix847mm`; the other ids are in `manifest.xml`, the store packages contain all of them.

The beta has its own app ID (`manifest.beta.xml`); keep its version and permissions the same as in `manifest.xml`. Upload it with "Beta App" checked, it is then visible to your own account only. Text and images for the store are in `docs/store`.

## License

[GNU AGPL v3.0](LICENSE) © 2026 Tristan Marl
