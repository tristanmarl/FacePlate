#!/bin/bash
# tools/burnin.sh: the face opened by "watch.py show" runs 24 hours of always-on, in about 90 seconds. Prints the
# simulator's verdict. Use the brightest settings, TimeFirst: 5=2 11=1, Pilot: 11=1 12=1. The terminal needs the
# permission to control the Mac (accessibility). Run nothing else meanwhile: next to two builds it once reported
# burn-in right at the start.
# With a second simulator it would click in that one, maybe of another project: both have the same name. Run show and
# this script inside one "tools/sim.sh <command>", which waits until the Mac is free and keeps others out.
[ "$(pgrep -f 'ConnectIQ.app/Contents/MacOS/simulator' | wc -l)" -eq 1 ] || { echo "needs exactly one open simulator"; exit 1; }
P='tell application "System Events" to tell (first process whose bundle identifier is "com.garmin.connectiq.simulator")'
# Menu and window can take a few seconds to appear.
osascript -e "$P" -e 'set frontmost to true' -e 'repeat 40 times' -e 'if exists menu bar 1 then exit repeat' -e 'delay 0.25' -e 'end repeat' -e 'click menu item "View Screen Heat Map" of menu "File" of menu bar 1' -e 'repeat 40 times' -e 'if exists window "Screen Burn-In Simulation" then exit repeat' -e 'delay 0.25' -e 'end repeat' -e 'delay 1.5' -e 'set w to window "Screen Burn-In Simulation"' -e 'click (first button of w whose title starts with "Toggle")' -e 'delay 1' -e 'click button "Start" of w' -e 'end tell' >/dev/null || exit 1
for i in $(seq 60); do
  sleep 2; r=$(osascript -e "$P" -e 'repeat with w in windows' -e 'if exists button "OK" of w then return value of static texts of w' -e 'end repeat' -e 'end tell' 2>/dev/null)
  [ -n "$r" ] && { echo "$r"; exit 0; }
done; echo "no result"; exit 1
