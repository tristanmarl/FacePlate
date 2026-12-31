# Performance baseline

Both apps, version 1.7.1, measured on 2026-12-31. Compare new versions with this one. All times are milliseconds, lower is better.

Watch and simulator times cannot be compared with each other: on the watch system calls and calculations are slow, in the simulator drawing is.

## On a Forerunner 965

Firmware 29.05, means of 3 rounds with `tools/bench.py prg`, read off the watch's screen.

| Scene | TimeFirst 1.7.0 | TimeFirst 1.7.1 | Pilot 1.7.0 | Pilot 1.7.1 |
|---|---:|---:|---:|---:|
| `first` | 793.3 | 668.3 | 891.1 | 765.8 |
| `second` | 18.5 | 18.4 | 24.2 | 21.2 * |
| `minute` | 39.6 | 33.0 | 74.6 | 61.3 * |
| `wake` | 69.6 | 40.9 | 109.9 | 60.2 |
| `return` | 785.9 | 43.9 | 864.6 | 80.1 |
| `aod` | 5.3 | 5.3 | 28.1 | 27.3 |
| `aodAll` | 82.4 | 54.0 | 109.1 | 79.4 |
| `aodNew` | 73.9 | 57.1 | 108.3 | 90.1 |
| `zone` | 20.8 | 20.5 | 24.1 | 21.2 * |
| `wakeZone` | 62.7 | 45.7 | 102.8 | 64.6 |
| `sweep` | | | 24.3 | not measured |
| `interval` | 34.1 | 32.9 | 40.6 | 35.9 * |

The released Pilot 1.7.1 itself was not timed on the watch. Its values are from two test builds of the same day: the last one had one more picture, with the hands, which was then taken out. Scenes that used it are marked * and come from the build before, with 32 bit pictures instead of 16.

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
| `drawSurface()`, the gray dial, once per start | 350 |

## In the simulator

Forerunner 965, SDK 9.2.0, Apple M1, `tools/bench.py time`, means of 30 calls (`sweep` 80, `interval` 25).

| Scene | TimeFirst 1.7.0 | TimeFirst 1.7.1 | Pilot 1.7.0 | Pilot 1.7.1 |
|---|---:|---:|---:|---:|
| `first` | 164.1 | 112.6 | 191.3 | 136.0 |
| `second` | 22.6 | 22.5 | 13.5 | 13.3 |
| `minute` | 32.1 | 31.7 | 19.8 | 19.0 |
| `wake` | 23.2 | 22.9 | 15.7 | 13.9 |
| `return` | 163.3 | 22.8 | 187.7 | 15.4 |
| `aod` | 8.3 | 8.0 | 8.1 | 8.2 |
| `aodAll` | 21.2 | 21.0 | 17.4 | 17.2 |
| `aodNew` | 23.5 | 23.5 | 28.1 | 27.5 |
| `zone` | 24.6 | 23.7 | 13.5 | 13.3 |
| `wakeZone` | 27.6 | 24.5 | 16.0 | 14.3 |
| `sweep` | | | 13.4 | 13.1 |
| `interval` | 25.6 | 24.6 | 17.0 | 16.5 |

The same code, measured twice in this run, differed by up to 5 %. Smaller changes mean nothing.

## Memory

Bytes in use in the simulator, `tools/bench.py memory`. A watch face may use 126792. The bitmaps are not in it, they are in the graphics memory.

| Face | Watch | On the face | Peak with the settings preview | App file |
|---|---|---:|---:|---:|
| TimeFirst 1.7.0 | Forerunner 965 | 42336 | 51720 | 31020 |
| TimeFirst 1.7.1 | Forerunner 965 | 43976 | 57200 | 31116 |
| TimeFirst 1.7.1 | fēnix 7 | 45216 | 58544 | 30780 |
| Pilot 1.7.0 | Forerunner 965 | 54952 | 70840 | 39100 |
| Pilot 1.7.1 | Forerunner 965 | 59568 | 79520 | 39852 |
| Pilot 1.7.1 | fēnix 7 | 59032 | 77496 | 38668 |

Graphics memory still free with the settings preview open, the worst case, both apps: 53 % on the Forerunner 170, 57 % on the Forerunner 165, 88 % on the fēnix 7S. Measured with a script that is not in this repository.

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

`tools/bench.py time` takes about two minutes, nothing else should run meanwhile. It compares 1.7.0, 1.7.1 and the working tree in one app, so all have the same conditions. Better than comparing with the tables here: measure 1.7.1 again in the same run. `tools/bench.py prg` builds the same app for the watch. The versions are at the top of `tools/bench.py`, all commands in its first lines.
