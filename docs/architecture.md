# Architecture

How TimeFirst and its analog sibling [TimeFirst Pilot](../pilot/README.md) work, on one page. It names no pixel positions and no complete file list, those are in the code. What the faces show and offer is in their READMEs ([TimeFirst](../timefirst/README.md), [Pilot](../pilot/README.md)), measured times and memory in [performance.md](performance.md).

## From data to screen

```mermaid
flowchart TD
    G["Garmin: complications, activity, weather, device settings"] -->|"once per wake-up"| D["DataFace<br>values, icons, surface"]
    S["Settings<br>stored on the watch"] --> D
    D --> F["FaceView<br>layout, each app its own"]
    H["Live heart rate"] -->|"every redraw, if shown"| F
    F -->|"only what has changed"| B["Kept picture"]
    B --> C["Canvas and Look<br>screen size and colors"]
    F -->|"what moves or is cheap"| C
    C --> W["Screen"]
```

There is no network, no background process and no phone part. Everything runs in the watch face itself, which gets 128 KB of memory.

## Two apps, one base

| Part | Where | Shared |
|---|---|---|
| Reading data, values as text, icons | `DataFace.mc`, the base class of `FaceView` | yes |
| Storing and choosing settings, preview | `Settings.mc` | yes |
| Screen size, colors and letters | `Canvas.mc`, `Look.mc`, `Font.mc` | yes |
| Tests of all this | `SharedTests.mc` | yes |
| Layout, what is redrawn when | `FaceView.mc` | no |
| Choices, defaults, press and hold | the app's own `...App.mc` | no |

Shared files are in `shared`, the `monkey.jungle` of each app adds them to its own.

## One layout for every watch

- **Size:** the code draws in the pixels of a 454 x 454 display. For other sizes `Canvas` scales every call; at 454 x 454 it is Garmin's own drawing object, at no cost.
- **Colors:** `Look.mc` exists for AMOLED and for MIP. On MIP, `tone()` turns every color into the closest of the 64.
- **Letters:** `Font.mc` exists twice. Most watches have Roboto Condensed in any size; nine lack it and get bitmap fonts for their screen width.
- The jungle files choose all three when building, so no watch carries the code of the others.

## When data is read

| Moment | What is read |
|---|---|
| Wake-up, or coming back to the face | everything, once |
| Every redraw while awake | the clock, and the heart rate if a field shows it |
| Asleep, AMOLED, time or hands and date | the clock; Pilot also what its triangle shows |
| Asleep, AMOLED with all data, and always on MIP | everything, once a minute |

`System.getDeviceSettings()` alone takes 10 ms on a watch, so it is not called while redrawing. Nothing subscribes to complications, so nothing wakes the code while asleep.

## What is redrawn

Drawing the dial takes longest, so a finished picture of it is kept and copied to the screen.

- **TimeFirst** keeps the dial with the arcs, the icons, the values and the time. The date, the seconds and the number of the heart rate are drawn on top each time.
- **Pilot** keeps everything but the hands, and a second picture of the empty dial (not on MIP) to clean up with.

Each part of a picture has a text that describes what it shows. If the text is the same, the part is not drawn again. **Anything new in a picture must go into its text, or it stays old.**

The pictures stay while the face is hidden and have 16 bit colors: with two of 32 bit, the Forerunner 965 did not open the settings. If there is no memory for them, everything is drawn directly.

## Settings

A setting is a number stored under a number. After a release neither may change its meaning, and new ones go to the end. Only changed settings are stored; a value that is not offered any more counts as the default. Looks are tried out on a second `FaceView` inside the settings, because Garmin cannot open a watch face from a menu.

## When something is missing

- No value: `--`, and an empty arc.
- Something not every watch has: checked before use, because the compiler accepts it and the face then stops. `everyChoiceDraws` tries every choice.
- No graphics memory: no kept picture, and Garmin's fonts instead of the bundled ones. `fullMemoryDraws` tries it.
- Odd or missing data: `oddDataDraws` tries it, with a low battery and every kind of weather.

## Tried and dropped

| Idea | Why not |
|---|---|
| Two pictures with 32 bit colors | the settings did not open on the Forerunner 965 |
| A dial with a gradient | the first start took 665 instead of 143 ms (TimeFirst) |
| Pilot: a picture with the hands below the sweeping second hand | slower on the watch: 22.5 instead of about 21 ms |
| Subscribing to complications | wakes the code; reading them all takes under 3 ms |
