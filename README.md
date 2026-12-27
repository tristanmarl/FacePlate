# FacePlate

Watch face for the Garmin Forerunner 965. Time and date first, then two configurable arcs and four configurable fields. Default: Body Battery (top arc), steps toward the daily goal (bottom arc), weather, next sunrise or sunset, heart rate, active calories. Below 20 % the battery always shows.

## Rules

- Only the Connect IQ SDK: no images except the mandatory launcher icon, no bundled fonts, no background service, no timers, no network.
- Data is read once per wake-up; only the heart rate is read on every redraw. Always-on draws only date and time and reads no other data.
- The four fields, the two arcs, the color, the icons (neutral or colored) and the always-on digits (filled or outlined) are set on the watch only: watch face list > FacePlate > Customize. There is no `settings.xml` on purpose. Looks are previewed on the face: up and down or the arrows to try, START or a tap elsewhere to keep, BACK to cancel.
- English only, whatever the watch language is: menu, field names, date.
- Fields are Garmin's native complications (`FIELDS` in `FacePlateApp.mc`), the chance of rain or empty; values come from the SDK, the menu names from `NAMES`, and each field has an icon drawn in `drawIcon`.
- An arc can show Body Battery, battery, stress, steps, floors, intensity minutes (toward Garmin's goals) or daylight (from sunrise to sunset). It is made of segments and lights up in the accent color. Its icon and exact value stand next to it; daylight shows the next sunrise or sunset.
- Press and hold on a field or an arc opens Garmin's app for it, on the date the calendar.
- Steps from 10000 are shortened in a field (12.8k) and exact next to an arc.
- 12/24 hours, °C/°F, meters/feet and km/miles follow the watch settings.
- Always-on moves one pixel a minute through a loop within 4 px of the center (burn-in protection). The active view lasts about ten seconds and stays put.
- One product (`fr965`), so coordinates are absolute pixels.

## Build

Connect IQ SDK 9.2.0 with its `bin` on `PATH`. `monkey.jungle` sets strict type checking and size optimization.

```sh
mkdir -p bin
KEY="$HOME/.garmin-keys/FacePlateDeveloperKey.der"
openssl genrsa 4096 | openssl pkcs8 -topk8 -nocrypt -outform DER -out "$KEY"   # once; keep a backup
monkeyc -f monkey.jungle -d fr965 -o bin/FacePlate.prg -y "$KEY"
connectiq && monkeydo bin/FacePlate.prg fr965
monkeyc -e -r -w -f monkey.jungle -o bin/FacePlate.iq -y "$KEY"             # store package
monkeyc -e -r -w -f monkey.beta.jungle -o bin/FacePlate-beta.iq -y "$KEY"   # beta package
```

To run it on the watch, copy `bin/FacePlate.prg` to `GARMIN/APPS` over USB.

The beta has its own app ID (`manifest.beta.xml`); keep its version and permissions the same as in `manifest.xml`. Upload it with "Beta App" checked, it is then visible to your own account only. Text and images for the store are in `docs/store`.

## License

[MIT](LICENSE) © 2026 Tristan Marl
