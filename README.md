# TimeFirst Pilot

**[Get TimeFirst Pilot in the Connect IQ Store](https://apps.garmin.com/apps/d36d8b24-5ac0-4bb8-b1a5-460f82a2c362)**, free. Prefer digits? TimeFirst is the digital version: [GitHub](https://github.com/tristanmarl/TimeFirst), [Connect IQ Store](https://apps.garmin.com/apps/4403927e-a1c0-4e17-82db-af7fac582542).

<p align="center"><img src="docs/makes-way.gif" width="480" alt="The fields and the date move out of the way of the hands"></p>

<p align="center">
  <img src="docs/store/screen-03-read-the-dial.jpg" width="32%" alt="The triangle at 12 is the battery, the minute ring the step goal, the amber dot the next sunset">
  <img src="docs/store/screen-04-colors.jpg" width="32%" alt="Eight colors: blue, green, lime, yellow, orange, pink, violet, silver">
  <img src="docs/store/screen-05-keep-it-clean.jpg" width="32%" alt="A clean dial without fields, ring and dot, and the always-on display">
</p>

Analog watch face in the style of a classic pilot's watch, for Garmin watches with a round AMOLED display such as the Forerunner 965 and 265 or the fēnix 8. Hands first, then day and date at 3 and three configurable fields, which can also be empty. Default: weather at 12, heart rate at 9, steps at 6. The dial itself shows the rest:

- The triangle at 12 is the battery. It is white, empties from the top and turns red below 20 %. Then the top field also shows the exact value, unless a field shows it already, and in always-on the mark at 12 is red.
- The minute ring lights up clockwise: steps toward the daily goal, or Body Battery, battery, stress, floors or intensity minutes, in the accent color. It can be off, then it is a plain minute track.
- The amber dot sits where the hour hand will be at the next sunrise or sunset. It can be off.

More:

- The second hand, in the accent color, sweeps in eight steps a second like an automatic movement, or ticks, or is off. It only runs while the watch is awake.
- Values from 10000 are shortened: 12840 steps show as 12.8k.
- The fields and the date move out of the way of the hands. With long values the icon makes room first; if there is still none, the hand covers the value for a few minutes. Or let nothing move: the hands are then see-through, or they cover the data like on a real watch.
- The fields, the minute ring, the sun dot, the color, the icons (gray or colored), the second hand and what happens to data under the hands are set on the watch only: watch face list > TimeFirst Pilot > Customize. Looks are previewed on the face: up and down or the arrows to try, START or a tap elsewhere to keep, BACK to cancel.
- Press and hold on a field, the triangle or the date opens Garmin's app for it.
- °C/°F, meters/feet, km/miles and 12/24 hours (sunrise, sunset) follow the watch settings.
- Always-on shows the same hands, dimmed, with day and date, and moves within 4 px (burn-in protection).
- English only, no images except the launcher icon, no bundled fonts, no network, no background service.

## Watches

Round AMOLED watches with Connect IQ 5.2 or newer:

- Forerunner 70, 165, 170, 265, 265S, 570, 965, 970
- fēnix 8 AMOLED, 8 Pro, 9, 9 Pro and E, tactix 8 AMOLED, quatix 8 and 8 Pro (AMOLED)
- epix (Gen 2), epix Pro, tactix 7 AMOLED, quatix 7 Sapphire and 7 Pro, MARQ (Gen 2)
- Venu 4, vívoactive 6
- D2 Mach 1, Mach 1 Pro, Mach 2, Mach 2 Pro, Air X15

Not the Solar and other 64-color models: they would need their own colors and always-on.

Worn on a Forerunner 965. The other watches are checked in the simulator only.

## Build

Connect IQ SDK 9.2.0 with its `bin` on `PATH`.

```sh
mkdir -p bin
KEY="$HOME/.garmin-keys/PilotPlateDeveloperKey.der"
# Only if there is none yet. Keep a backup: without this key the published app can never be updated.
[ -e "$KEY" ] || openssl genrsa 4096 | openssl pkcs8 -topk8 -nocrypt -outform DER -out "$KEY"
monkeyc -r -w -f monkey.jungle -d fr965 -o bin/TimeFirstPilot.prg -y "$KEY"
monkeyc -e -r -w -f monkey.jungle -o bin/TimeFirstPilot.iq -y "$KEY"             # store package
monkeyc -e -r -w -f monkey.beta.jungle -o bin/TimeFirstPilot-beta.iq -y "$KEY"   # beta package
connectiq && monkeydo bin/TimeFirstPilot.prg fr965
```

To run it on the watch, copy `bin/TimeFirstPilot.prg` to `GARMIN/APPS` over USB. For another watch, build it with its id, for example `-d fenix847mm`; the other ids are in `manifest.xml`, the store packages contain all of them.

The beta has its own app ID (`manifest.beta.xml`); keep its version and permissions the same as in `manifest.xml`. Upload it with "Beta App" checked, it is then visible to your own account only. Text and images for the store are in `docs/store`.

## License

[GNU AGPL v3.0](LICENSE) © 2026 Tristan Marl
