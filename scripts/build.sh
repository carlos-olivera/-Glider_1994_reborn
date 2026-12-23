#!/bin/bash
# Builds the app for the simulator into build/.
set -o pipefail
if ! xcodebuild -project Avioncito.xcodeproj -scheme Avioncito -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO build > build.log; then
  grep -E "error:|BUILD" build.log
  exit 1
fi
grep -E "warning: |BUILD" build.log
