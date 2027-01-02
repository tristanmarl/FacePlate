---
name: release-watchface
description: >-
  Release checklist for TimeFirst and/or TimeFirst Pilot: checking ERA crash logs,
  bumping versions, running proportional verification, building store and beta .iq
  packages, updating changelog/store assets, and tagging. Use when preparing a release.
---

# Release Runbook (TimeFirst / TimeFirst Pilot)

Read `CLAUDE.local.md` (gitignored) before any store submission. **Never push, tag externally, or publish to the Connect IQ Store unless Tristan explicitly asks.**

## 1. Check ERA Crash Reports First

Garmin retains reports for 30 days and only queries the latest published version:
- TimeFirst store ID: `4403927e-a1c0-4e17-82db-af7fac582542`
- Pilot store ID: `d36d8b24-5ac0-4bb8-b1a5-460f82a2c362`

```sh
SDK="$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")"
"$SDK/bin/era" -a <store-id>
```

## 2. Bump Versions

Update `version="..."` in **both** `manifest.xml` and `manifest.beta.xml` for each app being released (keep permissions and product lists in sync).

## 3. Verify Proportionally (per `CLAUDE.md`)

- **Small change release**: after normal development build + unit tests + one look, only build the packages (step 4).
- **Drawing / layout change**: also view on `fr265s` (360 px AMOLED) and `fr255s` (218 px MIP).
- **New API / resource / font / device-guarded change**: run `python3 tools/watch.py test [app] fr965 fr70 fenix7 fr255s vivoactive5`.
- **Always-on change**: run `tools/burnin.sh` (~90 s, inside `tools/sim.sh`) at brightest settings (`5=2 11=1` for TimeFirst; `11=1 12=1 15=1` for Pilot).
- **Speed-sensitive change**: compare with `1.8.0` via `python3 tools/bench.py time` (state time estimate first).

## 4. Build Store & Beta Packages

```sh
python3 tools/watch.py package [timefirst|pilot]
```
Outputs: `bin/TimeFirst.iq`, `bin/TimeFirst-beta.iq`, `bin/TimeFirstPilot.iq`, `bin/TimeFirstPilot-beta.iq`.

## 5. Update Docs & Store Assets

- Add an entry to `docs/changelog.md` (newest first); report simulator and physical-watch checks separately.
- Update `docs/architecture.md` if data flow, caching, or shared structure changed.
- Update `<app>/docs/store/listing.md` ("What's new" goes at the top, max 4000 chars).
- Only regenerate store pictures (`python3 tools/pictures.py [app]`) if the face looks different or fields changed (`tools/pictures.swift:values()`).

## 6. Commit & Tag (only when Tristan asks)

- Tags: `timefirst-vX.Y.Z` and `pilot-vX.Y.Z`.
- GitHub Actions runs `rafiki lint` on push; builds, tests, signing, and store submissions stay on this Mac.
