#!/usr/bin/env bash
# Run against one disposable simulator. No personal app, account or audio input.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
case "${1:-}" in
  duo)
    expected=1
    device="com.apple.CoreSimulator.SimDeviceType.iPhone-Duo"
    selection="-only-testing:AppleFlowsUITests/FlowTests/testDuoEditor"
    ;;
  ipad)
    expected=3
    device="com.apple.CoreSimulator.SimDeviceType.iPad-Air-11-inch-M4"
    selection="-skip-testing:AppleFlowsUITests/FlowTests/testDuoEditor"
    ;;
  *) echo "Usage: $0 duo|ipad" >&2; exit 2 ;;
esac
work="$(mktemp -d)"
udid=""
cleanup() {
  if [[ -n "$udid" ]]; then
    xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
    xcrun simctl delete "$udid"
  fi
  rm -rf "$work"
}
trap cleanup EXIT

# A point release can ship a separate runtime specifically for Duo.
runtime="$(xcrun simctl list runtimes --json | python3 -c '
import json, sys
matches = [
    (tuple(map(int, r["version"].split("."))), r["identifier"])
    for r in json.load(sys.stdin)["runtimes"]
    if r["isAvailable"] and r["name"].startswith("iOS 27.")
    and any(d["identifier"] == sys.argv[1] for d in r["supportedDeviceTypes"])
]
if not matches:
    sys.exit("No compatible iOS 27 runtime for " + sys.argv[1])
print(max(matches)[1])
' "$device")"
udid="$(xcrun simctl create "Swift Skills $1 $$" "$device" "$runtime")"
echo "Testing $device with $runtime"
flags='$(inherited)'
frameworks="$(xcrun --sdk iphonesimulator --show-sdk-platform-path)/Developer/Library/Frameworks"
if [[ "$1" == duo ]]; then
  if [[ -e "$frameworks/XCUIAutomation.framework/Headers/XCUIHinge.h" ]]; then
    flags="$flags HAS_XCUI_HINGE"
    echo "Running simulated hinge changes"
  else
    echo "Running editor width changes on the outer display. Hinge control needs Xcode 27.3 or later."
  fi
fi
xcodebuild test -project "$root/tests/AppleFlows/AppleFlows.xcodeproj" \
  -scheme AppleFlows -destination "platform=iOS Simulator,id=$udid" \
  -derivedDataPath "$work/DerivedData" -jobs 2 -parallel-testing-enabled NO \
  -resultBundlePath "$work/Flows.xcresult" \
  "SWIFT_ACTIVE_COMPILATION_CONDITIONS=$flags" "$selection"

# A misspelled test filter can still return success with no tests selected.
xcrun xcresulttool get test-results summary --path "$work/Flows.xcresult" | python3 -c '
import json, sys
summary = json.load(sys.stdin)
expected = int(sys.argv[1])
if summary["totalTestCount"] != expected or summary["passedTests"] != expected:
    sys.exit(f"Expected {expected} passing tests. Got {summary}")
print(f"Verified {expected} passing simulator tests.")
' "$expected"
