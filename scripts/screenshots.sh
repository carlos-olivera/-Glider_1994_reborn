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

running() { [[ "$(xcrun simctl spawn "$device" launchctl list)" == *org.avioncito.game* ]]; }

explain() { # launch arguments: runs the app again under the debugger and prints where it stops
  local pid
  # shellcheck disable=SC2086
  pid=$(xcrun simctl launch --terminate-running-process --wait-for-debugger "$device" org.avioncito.game $1 | awk '{print $NF}')
  xcrun lldb --batch -p "$pid" -o continue -k "thread info" -k "thread backtrace" -k "frame variable" -k quit 2>&1 | tail -80 | cut -c1-500 &
  local debugger=$!
  (sleep 150; kill $debugger) 2> /dev/null &
  wait $debugger || true
}

capture() { # name, launch arguments, then the seconds to wait before each picture
  local name=$1 args=$2; shift 2
  # shellcheck disable=SC2086
  xcrun simctl launch --terminate-running-process "$device" org.avioncito.game $args
  local n=1
  for wait in "$@"; do
    sleep "$wait"
    if ! running; then
      echo "The app stopped during $name"
      explain "$args"
      exit 1
    fi
    xcrun simctl io "$device" screenshot "$out/$name-$n.png"
    n=$((n + 1))
  done
}
capture plain "-plain YES -demo 1" 6
capture intro "" 3 2 2 5
capture vestibule "-demo 0" 3 2
capture archive "-demo 1" 4 2
capture gallery "-demo 2" 5 3
capture greenhouse "-demo 3" 5 3
capture bellows "-demo 4" 5 3
capture clockroom "-demo 5" 5 3
capture moth "-demo 6" 5 3
capture dynamo "-demo 7" 5 3
capture dome "-demo 8" 6 4 3 2
