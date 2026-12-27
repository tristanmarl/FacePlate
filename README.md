# FacePlate

Watch face for the Garmin Forerunner 965. Time and date first, then battery (upper arc), steps toward the daily goal (lower arc) and four configurable fields. Default: weather, next sunrise or sunset, heart rate, total calories.

## Rules

- Only the Connect IQ SDK: no images except the mandatory launcher icon, no bundled fonts, no background service, no timers, no network.
- Data is read once per wake-up; only the heart rate is read on every redraw. Always-on draws four texts and reads no other data.
- The four fields and the accent color are set on the watch only: watch face list > FacePlate > Customize. There is no `settings.xml` on purpose.
- Fields are Garmin's native complications (`FIELDS` in `FacePlateApp.mc`); values and names come from the SDK. Types that need a unit conversion are left out.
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
```

To run it on the watch, copy `bin/FacePlate.prg` to `GARMIN/APPS` over USB.
