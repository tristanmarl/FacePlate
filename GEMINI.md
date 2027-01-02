# GEMINI.md

Pointer to the canonical documentation for TimeFirst (`timefirst/`) and TimeFirst Pilot (`pilot/`). Keep product decisions and historical facts in `CLAUDE.md` and `pilot/CLAUDE.md` rather than duplicating them here.

## Canonical Docs (read before making changes)

- **[CLAUDE.md](CLAUDE.md)** — Product decisions (do not reopen), compatibility contracts, how TimeFirst & shared code work, known hardware/SDK facts, and development rules.
- **[pilot/CLAUDE.md](pilot/CLAUDE.md)** — Pilot-specific decisions, caching keys, `setFill`/hand rules, and performance notes. Read before editing anything in `pilot/`.
- **[docs/architecture.md](docs/architecture.md)** — One-page overview of data flow, shared files, and caching. Update when these change.
- **[docs/changelog.md](docs/changelog.md)** — Add new change and release entries here (newest first).
- **[docs/performance.md](docs/performance.md)** — 1.8.0+ watch and simulator baselines.
- **`CLAUDE.local.md`** (gitignored) — Private store-submission workflow and local working preferences; read on demand for releases or store updates.

## Always-Active Guardrails

1. **Keys & external actions**: Signing keys are `~/.garmin-keys/TimeFirstDeveloperKey.der` and `~/.garmin-keys/TimeFirstPilotDeveloperKey.der`. Never create new keys, commit, print, or upload them. Never push, create remotes, or publish to the Connect IQ Store unless Tristan asks.
2. **Two apps, one `shared/`**: A change in `shared/` affects both TimeFirst and TimeFirst Pilot — test both.
3. **Shared Mac simulator queue**: Never launch or `pkill` simulators outside `tools/watch.py` or `tools/sim.sh` (2-slot queue shared with NextSet and ColdStart). Max 3 concurrent `monkeyc` processes (8 GB Mac).
4. **Test failures, not just happy paths**: For any new resource, SDK call, or device group, test what happens when data is missing, graphics memory is full, or on the weakest watch — and verify the test fails when the fix/guard is removed.
5. **Honest reporting & cost awareness**: Report simulator and physical-watch results separately. State estimated time before runs taking more than a few minutes. Builds, tests, signing, and store submissions stay on this Mac (GitHub only runs `rafiki lint`).
