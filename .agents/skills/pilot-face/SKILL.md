---
name: pilot-face
description: >-
  Pointer and quick workflow for TimeFirst Pilot (the analog watch face in pilot/).
  Use before reading, editing, or debugging anything in pilot/.
---

# TimeFirst Pilot

Always read **[pilot/CLAUDE.md](../../../pilot/CLAUDE.md)** before modifying anything in `pilot/`. It is the single source of truth for Pilot's design decisions, setting indices, `dialBack`/`_face` cache keys (`_shown`, `_shownTriangle`, `_shownLit`, `_shownSpots`), `setFill`/`_alpha` constraints, `freeShift()`/`BANDS`, sweeping second hand timer, and verification steps.

## Key Files

- `pilot/source/TimeFirstPilotApp.mc` — settings indices/defaults, menus, `shownField()`, `zoneMark()`, `SPOTS`/`shifts`, `FaceDelegate.typeAt()`.
- `pilot/source/FaceView.mc` — dial/hand/ring/triangle drawing, `dialBack` + `_face` caching, `freeShift()`, sweeping `_timer`.
- `pilot/source/FaceTests.mc` — Pilot-specific unit tests (`pressFindsTheField`, `zoneMarkFollowsTheHourHand`, notification triangle tests).
- `pilot/manifest.xml` & `pilot/manifest.beta.xml` — keep version and permissions in sync.

## Quick Verification After Editing `pilot/`

```sh
python3 tools/watch.py test pilot fr965 fr70 fenix7
```
- `fr70` catches unguarded `setFill` / `floorsClimbed` calls.
- If `updateFace()` or dirty-rect cleaning changed, also inspect `fr265s` and `fr255s` via `tools/watch.py show`.
