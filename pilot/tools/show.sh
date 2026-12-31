#!/bin/bash
# tools/show.sh <log> <seconds> <face.prg> <device>: started detached by "watch.py show". Keeps a
# simulator of its own until it gets TERM, the simulator is closed or the seconds are over.
source "$(dirname "$0")/sim.sh"
log="$1" seconds="$2" run=""
shift 2
trap sim_release EXIT
trap exit HUP INT TERM
sim_acquire || exit 1
# Only from here on: without a place, sim_stop ends every simulator.
trap '[ -n "$run" ] && kill $run 2>/dev/null; sim_stop; sim_release' EXIT
sim_start || exit 1
echo "pid $(sim_pid)"
# watch.py stops listening here.
exec > /dev/null 2>&1
# The pattern never matches: monkeydo stays until the face is no longer shown.
sim_run "$log" "$seconds" '^END OF SHOW$' "$@" &
run=$!
end=$((SECONDS + seconds))
while [ $SECONDS -lt $end ] && kill -0 $run 2>/dev/null; do sleep 1; done
