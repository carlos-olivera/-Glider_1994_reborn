#!/bin/bash
# Runs the app in the simulator and captures the intro and each room.
# Usage: scripts/screenshots.sh <Avioncito.app> <output folder>
set -euo pipefail
app=$1 out=$2
mkdir -p "$out"
device=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = [d for runtime, ds in json.load(sys.stdin)["devices"].items() if "iOS" in runtime for d in ds]
phones = [d for d in devices if d["name"].startswith("iPhone")]
print(next((d for d in phones if "Pro" in d["name"]), phones[0])["udid"])')
xcrun simctl boot "$device" || true
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$app"

capture() { # name, launch arguments, then the seconds to wait before each picture
  local name=$1 args=$2; shift 2
  # shellcheck disable=SC2086
  xcrun simctl launch --terminate-running-process "$device" org.avioncito.game $args
  local n=1
  for wait in "$@"; do
    sleep "$wait"
    xcrun simctl io "$device" screenshot "$out/$name-$n.png"
    n=$((n + 1))
  done
}
capture intro "" 3 2 2 5
capture vestibule "-demo 0" 4 2
capture gallery "-demo 1" 4 3
capture conservatory "-demo 2" 4 3
capture clockroom "-demo 3" 4 2
capture dynamo "-demo 4" 4 2
xcrun simctl spawn "$device" launchctl list | grep -q org.avioncito.game || { echo "The app is no longer running"; exit 1; }
