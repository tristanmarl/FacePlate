# PilotPlate

Analog watch face for the Garmin Forerunner 965 in the style of a classic pilot's watch. Hands first, then day and date at 3 and three configurable fields, which can also be empty. Default: weather at 12, heart rate at 9, steps at 6. The dial itself shows the rest:

- The triangle at 12 is the battery. It is white, empties from the top and turns red below 20 %. Then the top field also shows the exact value, unless a field shows it already, and in always-on the mark at 12 is red.
- The minute ring lights up clockwise: steps toward the daily goal, or Body Battery, battery, stress, floors or intensity minutes, in the accent color.
- The amber dot (ice blue with an amber, yellow or lume orange accent) sits where the hour hand will be at the next sunrise or sunset.

More:

- The second hand, in the accent color, sweeps in eight steps a second like an automatic movement, or ticks, or is off. It only runs while the watch is awake.
- Values from 10000 are shortened: 12840 steps show as 12.8k.
- The fields and the date move out of the way of the hands. With long values the icon makes room first; if there is still none, the hand covers the value for a few minutes. Or choose see-through hands, then nothing moves.
- The fields, the minute ring, the color, the icons (neutral or colored), the second hand and the hands are set on the watch only: watch face list > PilotPlate > Customize. Looks are previewed on the face: up and down or the arrows to try, START or a tap elsewhere to keep, BACK to cancel.
- Press and hold on a field, the triangle or the date opens Garmin's app for it.
- °C/°F, meters/feet, km/miles and 12/24 hours (sunrise, sunset) follow the watch settings.
- Always-on shows the same hands, dimmed, with day and date, and moves within 4 px (burn-in protection).
- English only, no images except the launcher icon, no bundled fonts, no network, no background service.

## Build

Connect IQ SDK 9.2.0 with its `bin` on `PATH`.

```sh
mkdir -p bin
KEY="$HOME/.garmin-keys/PilotPlateDeveloperKey.der"
openssl genrsa 4096 | openssl pkcs8 -topk8 -nocrypt -outform DER -out "$KEY"   # once; keep a backup
monkeyc -r -w -f monkey.jungle -d fr965 -o bin/PilotPlate.prg -y "$KEY"
monkeyc -e -r -w -f monkey.jungle -o bin/PilotPlate.iq -y "$KEY"             # store package
monkeyc -e -r -w -f monkey.beta.jungle -o bin/PilotPlate-beta.iq -y "$KEY"   # beta package
connectiq && monkeydo bin/PilotPlate.prg fr965
```

To run it on the watch, copy `bin/PilotPlate.prg` to `GARMIN/APPS` over USB.

The beta has its own app ID (`manifest.beta.xml`); keep its version and permissions the same as in `manifest.xml`. Upload it with "Beta App" checked, it is then visible to your own account only. Text and images for the store are in `docs/store`.

## License

[MIT](LICENSE) © 2026 Tristan Marl
