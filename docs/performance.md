# Performance baseline

Both apps, versions 1.7.0, 1.7.1, 1.8.0 (matte dial) and, on the watch only, 1.9.0 and 1.10.0 (Pilot's drawn numerals). Measured on 2026-12-31. Compare new versions with this. All times are milliseconds, lower is better.

Watch and simulator times cannot be compared with each other: on the watch system calls and calculations are slow, in the simulator drawing is.

## On a Forerunner 965

Firmware 29.05, means of 3 rounds with `tools/bench.py prg`, all from one run, read off the watch's screen.

| Scene | TimeFirst 1.7.0 | 1.7.1 | 1.8.0 | Pilot 1.7.0 | 1.7.1 | 1.8.0 |
|---|---:|---:|---:|---:|---:|---:|
| `first` | 800.9 | 665.2 | 143.2 | 880.0 | 760.6 | 284.8 |
| `second` | 19.4 | 18.6 | 18.9 | 24.1 | 21.4 | 23.7 |
| `minute` | 39.9 | 33.1 | 32.3 | 74.5 | 61.1 | 60.9 |
| `wake` | 62.9 | 39.1 | 38.2 | 103.7 | 55.4 | 55.9 |
| `return` | 775.9 | 41.2 | 41.6 | 862.2 | 76.8 | 76.6 |
| `aod` | 5.5 | 5.2 | 5.2 | 27.3 | 26.6 | 26.7 |
| `aodAll` | 77.0 | 53.1 | 52.9 | 102.6 | 76.4 | 75.8 |
| `aodNew` | 70.7 | 55.9 | 55.9 | 105.7 | 86.3 | 85.9 |
| `zone` | 20.8 | 20.7 | 20.9 | 24.2 | 21.1 | 21.5 |
| `wakeZone` | 57.6 | 42.9 | 43.2 | 99.4 | 60.3 | 59.6 |
| `sweep` |  |  |  | 25.2 | 18.0 | 18.1 |
| `interval` | 35.9 | 33.9 | 32.6 | 39.0 | 34.1 | 38.5 |

Pilot's `second` and `interval` differ between 1.7.1 and 1.8.0, although nothing they run has changed. `zone`, the same redraw with another field, does not. So differences of 2 to 4 ms can be chance.

### 1.9.0

The same watch and day, but a separate run with 5 rounds, without 1.8.0 in it. The code is that of 1.9.0, built before the version number changed. Pilot twice: the triangle with the battery (default) and with steps.

| Scene | TimeFirst | Pilot, battery | Pilot, steps |
|---|---:|---:|---:|
| `first` | 144.4 | 286.6 | 284.5 |
| `second` | 19.7 | 21.3 | 21.6 |
| `minute` | 32.6 | 64.2 | 60.9 |
| `wake` | 38.7 | 56.2 | 57.0 |
| `return` | 41.5 | 76.9 | 76.7 |
| `aod` | 5.3 | 28.8 | 32.1 |
| `aodAll` | 52.7 | 76.3 | 76.4 |
| `aodNew` | 56.0 | 89.2 | 86.6 |
| `zone` | 20.8 | 21.5 | 21.5 |
| `wakeZone` | 43.1 | 60.1 | 60.5 |
| `sweep` |  | 17.8 | 17.9 |
| `interval` | 32.7 | 34.6 | 34.6 |

Only Pilot's `aod` is meant to differ: since 1.9.0 the triangle shows its value there. In the same run, with a full triangle and the new hour marks, it took 27.9 ms. The rest is as in 1.8.0, within the 2 to 4 ms that can be chance.

### 1.10.0

The same watch and day, 3 rounds with 1.8.0 in the same run, read off the watch's screen.

| Scene | TimeFirst 1.8.0 | 1.10.0 | Pilot 1.8.0 | 1.10.0 |
|---|---:|---:|---:|---:|
| `first` | 144.5 | 144.2 | 283.7 | 281.8 |
| `second` | 18.9 | 18.8 | 21.4 | 21.5 |
| `minute` | 32.3 | 32.8 | 60.9 | 60.7 |
| `wake` | 39.2 | 39.4 | 56.5 | 56.8 |
| `return` | 42.5 | 43.9 | 77.5 | 77.2 |
| `aod` | 5.3 | 5.2 | 26.6 | 28.3 |
| `aodAll` | 53.8 | 53.9 | 76.8 | 77.3 |
| `aodNew` | 57.2 | 57.1 | 86.9 | 87.5 |
| `zone` | 21.2 | 21.0 | 21.5 | 21.5 |
| `wakeZone` | 44.3 | 44.1 | 60.4 | 61.1 |
| `sweep` |  |  | 17.8 | 17.9 |
| `interval` | 32.7 | 32.7 | 34.9 | 34.3 |

Pilot's numerals as strokes instead of Roboto and its new hour marks cost nothing, also not in `first`, where the dial is drawn. In the simulator `first` takes 10 ms longer. `aod` differs since 1.9.0, see there.

### Outlined icons, first version

2027-01-01, 3 rounds, all from one run, read off the watch's screen. The working tree of that morning beside 1.10.1.

| Scene | TimeFirst 1.10.1 | new | Pilot 1.10.1 | new |
|---|---:|---:|---:|---:|
| `first` | 145.8 | 148.1 | 260.2 | 286.6 |
| `second` | 18.8 | 31.8 | 21.7 | 21.6 |
| `minute` | 32.3 | 44.8 | 61.6 | 62.6 |
| `wake` | 42.1 | 54.7 | 59.1 | 60.3 |
| `return` | 44.7 | 58.1 | 80.1 | 81.4 |
| `aod` | 6.1 | 6.0 | 28.5 | 28.4 |
| `aodAll` | 57.3 | 73.1 | 79.6 | 84.6 |
| `aodNew` | 57.7 | 75.4 | 89.4 | 97.7 |
| `zone` | 16.3 | 33.1 | 21.4 | 21.4 |
| `wakeZone` | 46.7 | 59.0 | 63.7 | 64.7 |
| `sweep` |  |  | 17.8 | 17.9 |
| `interval` | 34.0 | 41.1 | 34.5 | 34.1 |

TimeFirst drew six outlined icons on every redraw: 13 ms more, much more than the 2 ms in the simulator. Pilot keeps its icons in a picture and was as fast as before, except for always-on with the whole dial. Since then TimeFirst keeps icons and values in its picture too, and draws only the number of the heart rate each time. In the simulator `second` went from 22.4 to 13.0 ms with that (1.10.1 beside it, means) and `first` from 44 to 94, because lines on a bitmap are slow there; the watch is in the next table. The scenes have fixed values: a wake-up with new values draws the whole picture again and takes longer than `wake`.

### Outlined icons, kept in the picture

The same watch and day, 3 rounds, all from one run, read off the watch's screen.

| Scene | TimeFirst 1.10.1 | new | Pilot 1.10.1 | new |
|---|---:|---:|---:|---:|
| `first` | 146.1 | 159.2 | 271.0 | 287.3 |
| `second` | 19.0 | 14.7 | 21.7 | 21.4 |
| `minute` | 32.6 | 27.8 | 61.0 | 62.6 |
| `wake` | 42.1 | 38.6 | 59.4 | 60.4 |
| `return` | 44.6 | 41.4 | 81.1 | 81.2 |
| `aod` | 5.7 | 6.1 | 28.4 | 28.6 |
| `aodAll` | 54.3 | 77.2 | 79.4 | 83.6 |
| `aodNew` | 57.3 | 75.9 | 93.3 | 93.9 |
| `zone` | 15.8 | 17.1 | 21.7 | 21.5 |
| `wakeZone` | 46.7 | 44.9 | 63.6 | 64.2 |
| `sweep` |  |  | 17.7 | 17.9 |
| `interval` | 34.0 | 26.7 | 34.9 | 34.1 |

TimeFirst's redraw every second takes 4 ms less than in 1.10.1, the first one 13 ms more. Always-on with all data takes 23 ms more, once a minute: it has no kept picture.

### What Garmin's functions cost there

With the profiler, which adds some time of its own.

| Call | ms |
|---|---:|
| `System.getDeviceSettings()` | 10 to 12 |
| `ActivityMonitor.getInfo()` | 2.3 to 2.5 |
| `getDc()` of a bitmap as large as the screen | 9 to 20 |
| creating such a bitmap | 12 (16 bit), 22 (32 bit) |
| all complications of a face together | 2.3 to 2.7 |
| all stored settings of a face together | 0.8 to 0.9 |
| `setColor()`, `fillRectangle()` | 0.06, 0.07 |
| `drawSurface()` up to 1.7.1, a gradient in 1400 rows, once per start | 350 |

## In the simulator

Forerunner 965, SDK 9.2.0, Apple M1, `tools/bench.py time`, medians of 30 calls (`sweep` 80, `interval` 25), all from one run.

| Scene | TimeFirst 1.7.0 | 1.7.1 | 1.8.0 | Pilot 1.7.0 | 1.7.1 | 1.8.0 |
|---|---:|---:|---:|---:|---:|---:|
| `first` | 182 | 120.5 | 45 | 198.5 | 135.5 | 76 |
| `second` | 23 | 23 | 23 | 14 | 13.5 | 14 |
| `minute` | 33 | 33 | 29.5 | 22 | 21 | 21 |
| `wake` | 23 | 23 | 23 | 16 | 14 | 14 |
| `return` | 176.5 | 23 | 23 | 201.5 | 15 | 15 |
| `aod` | 8.5 | 8 | 8 | 8 | 8 | 9 |
| `aodAll` | 22 | 22 | 22 | 19 | 18 | 18 |
| `aodNew` | 24 | 24 | 24 | 29 | 27 | 28 |
| `zone` | 24 | 24 | 24 | 14 | 13 | 14 |
| `wakeZone` | 25 | 25 | 25 | 16 | 14 | 15 |
| `sweep` |  |  |  | 13 | 13 | 13 |
| `interval` | 26 | 25 | 25 | 17 | 17 | 17 |

The same code, measured twice in one run, differed by up to 5 % in the means. Smaller changes mean nothing.

### After 1.10.1, the new layout and the outlined icons

The working tree of 2027-01-01 beside 1.10.1, `tools/bench.py time`, medians of one run, before TimeFirst kept its icons in the picture.

| Scene | TimeFirst 1.10.1 | new | Pilot 1.10.1 | new |
|---|---:|---:|---:|---:|
| `first` | 48 | 55.5 | 97 | 111.5 |
| `second` | 23 | 25 | 14 | 14 |
| `minute` | 32 | 33 | 22 | 21 |
| `wake` | 24 | 25 | 15 | 15 |
| `return` | 23 | 25 | 16 | 15.5 |
| `aod` | 9 | 8.5 | 9 | 9 |
| `aodAll` | 22 | 24 | 20 | 28 |
| `aodNew` | 24 | 27 | 29 | 39 |
| `zone` | 25 | 26.5 | 13 | 14 |
| `wakeZone` | 26 | 26.5 | 15 | 15 |
| `interval` | 26 | 28 | 17 | 17 |
| `sweep` |  |  | 14 | 14 |

The icons are many short lines now instead of a few filled shapes. TimeFirst draws them on every redraw, 2 ms more, Pilot only when a field changes or moves.

## Memory

Bytes in use in the simulator, `tools/bench.py memory`. A watch face may use 126792. The bitmaps are not in it, they are in the graphics memory.

| Face | Watch | On the face | Peak with the settings preview | App file |
|---|---|---:|---:|---:|
| TimeFirst 1.7.0 | Forerunner 965 | 42336 | 51720 | 31020 |
| TimeFirst 1.7.1 | Forerunner 965 | 43976 | 57200 | 31116 |
| TimeFirst 1.7.1 | fēnix 7 | 45216 | 58544 | 30780 |
| TimeFirst 1.8.0 | Forerunner 965 | 43232 | 56392 | 30588 |
| TimeFirst 1.8.0 | fēnix 7 | 44656 | 57920 | 30300 |
| Pilot 1.7.0 | Forerunner 965 | 54952 | 70840 | 39100 |
| Pilot 1.7.1 | Forerunner 965 | 59568 | 79520 | 39852 |
| Pilot 1.7.1 | fēnix 7 | 59032 | 77496 | 38668 |
| Pilot 1.8.0 | Forerunner 965 | 59120 | 79008 | 39468 |
| Pilot 1.8.0 | fēnix 7 | 58568 | 76968 | 38268 |

Graphics memory still free with the settings preview open, the worst case, both apps in 1.7.1: 53 % on the Forerunner 170, 57 % on the Forerunner 165, 88 % on the fēnix 7S. Measured with a script that is not in this repository. Since 1.8.0 TimeFirst holds one picture as large as the screen instead of two.

## The scenes

| Scene | What is timed |
|---|---|
| `first` | A new face with its first redraw, nothing in memory |
| `second` | A redraw one second later |
| `minute` | A redraw one minute later |
| `wake` | Raising the wrist within the same minute: `onExitSleep()` and the redraw |
| `return` | Coming back from the settings or a widget: `onShow()` and the redraw |
| `aod` | Always-on with the time (Pilot: the hands) and the date |
| `aodAll` | Always-on with all data (Pilot: the whole dial) |
| `aodNew` | `aodAll`, bright, in the colors of the awake face, with a second time zone |
| `zone`, `wakeZone` | `second` and `wake` with a second time zone |
| `sweep` | Pilot only: a redraw 125 ms later, as with the sweeping second hand |
| `interval` | From one redraw to the next when the face asks for them without a pause |

The benchmark app shows fixed values: it may not read complications and does not read stored settings. Not measured at all: battery use.

## Measuring again

`tools/bench.py time` takes about two minutes, nothing else should run meanwhile. It compares 1.8.0, 1.10.1 and the working tree in one app, so all have the same conditions. Better than comparing with the tables here: measure 1.8.0 again in the same run. `tools/bench.py prg` builds the same app for the watch. The versions are at the top of `tools/bench.py`, all commands in its first lines.

## Bundled fonts

Nine watches carry Roboto Condensed as bitmap fonts. What that costs, measured on the Forerunner 965 on 2027-01-01 with `tools/bench.py fonts`: the same code twice, once with the letters of the watch (vector) and once with the bundled ones (bitmap). Mean ms; `fonts` is ten rounds of asking for all fonts of the face. The nine watches may be faster or slower, nothing was measured on one of them. The Forerunner 965 itself keeps the vector font.

| Scene | TimeFirst bitmap | TimeFirst vector | Pilot bitmap | Pilot vector |
|---|---|---|---|---|
| `first` | 202.9 | 157.2 | 305.3 | 248.2 |
| `second` | 24.8 | 15.3 | 21.6 | 21.7 |
| `minute` | 44.9 | 28.8 | 69.1 | 62.5 |
| `wake` | 45.3 | 35.8 | 59.4 | 57.3 |
| `return` | 48.4 | 38.1 | 82.5 | 78.1 |
| `aod` | 12.9 | 5.9 | 29.7 | 28.2 |
| `aodAll` | 83.6 | 71.4 | 86.3 | 80.3 |
| `aodNew` | 86.2 | 73.4 | 100.7 | 90.5 |
| `zone` | 26.2 | 16.5 | 22.6 | 21.7 |
| `wakeZone` | 49.7 | 39.8 | 63.7 | 62.3 |
| `sweep` | - | - | 17.9 | 18.1 |
| `interval` | 34.6 | 27.5 | 34.4 | 35.1 |
| `fonts` | 73.4 | 24.8 | 29.4 | 10.6 |
