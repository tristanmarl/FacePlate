---
name: watch-dev
description: >-
  Build, check API compatibility, run unit tests, preview in the Connect IQ simulator,
  and benchmark TimeFirst or TimeFirst Pilot. Use whenever compiling, testing, visually
  inspecting, or profiling watch face changes.
---

# TimeFirst Build, Test & Benchmark Workflow

All build, check, test, and preview commands run through `tools/watch.py`, and performance/memory/watchdog checks run through `tools/bench.py`. Both read the SDK path from `~/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg` and signing keys from `~/.garmin-keys/`.

## Everyday Commands

```sh
# 1. Fast API symbol check across all 55 watches (~1 s, also runs before build/test/package)
python3 tools/watch.py check

# 2. Strict release builds (fr965 also copied to bin/TimeFirst.prg / bin/TimeFirstPilot.prg)
python3 tools/watch.py build [timefirst|pilot] [device ...]

# 3. Unit tests in isolated simulator slots (runs both apps in parallel if no app given)
python3 tools/watch.py test [timefirst|pilot] [device ...]
# Recommended device matrix for thorough verification:
#   fr965      - reference 454 px AMOLED (vector fonts)
#   fr70       - lacks setFill and floorsClimbed
#   fenix7     - 260 px MIP (vector fonts, 64 colors)
#   fr255s     - 218 px MIP (smallest screen, bitmap fonts, 120k watchdog)
#   vivoactive5 - 390 px AMOLED (bitmap fonts, lacks floorsClimbed & timeToRecovery)

# 4. Visual preview in a fresh simulator (auto-closes after 5 min or on `stop`)
python3 tools/watch.py show timefirst fr965 time=2026-03-28T10:08
python3 tools/watch.py show pilot fr265s asleep 11=1 12=1
python3 tools/watch.py show timefirst fr255s lang=7
python3 tools/watch.py stop

# 5. Pixel-diff two screenshots inside a bounding box (l,t,r,b)
python3 tools/watch.py compare a.png b.png 0,0,454,454
```

## Benchmarking & Profiling (`tools/bench.py`)

Only run when a change affects rendering speed, allocations, or heavy callbacks. Tell Tristan the expected time before multi-minute runs.

```sh
python3 tools/bench.py time [device ...]   # ~2 min; compares 1.8.0, 1.10.1, NOW in one app
python3 tools/bench.py memory              # Heap usage & .prg size (fr965, fenix7)
python3 tools/bench.py budget              # Watchdog share on fr965, fr265s, fenix7, fr255s
python3 tools/bench.py prg                 # Build bin/TFBench.prg for physical fr965
python3 tools/bench.py faces               # Build profiler-enabled real faces for fr965
python3 tools/bench.py profile [file.PRF]  # Profile NOW in sim or parse watch .PRF
python3 tools/bench.py fonts [time]        # Compare vector vs bitmap font cost
```

## Font Regeneration

Whenever a new font size or character is added to `shared/source-bitmap/Font.mc`:
1. Update `tools/fonts.swift`, `shared/source-bitmap/Font.mc`, and `fontsLoad()` in `shared/source/SharedTests.mc`.
2. Run `swift tools/fonts.swift` to regenerate `shared/fonts-{218,260,390,416,454}/`.
3. Run `python3 tools/watch.py test fr255s vivoactive5`.

## Shared Simulator Rules

- Never launch or `pkill` the Connect IQ simulator manually. `tools/sim.sh` coordinates 2 shared simulator slots across TimeFirst, NextSet, and ColdStart.
- For exclusive single-simulator operations (like `tools/burnin.sh`), wrap the command in `tools/sim.sh <command>`.
- Remember: simulator times do not reflect watch times (`System.getDeviceSettings()` is 10–12 ms on watch; `getDc()` is 9–20 ms).
