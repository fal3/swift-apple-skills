#!/usr/bin/env bash
# Exercise the fallback with synthetic decisions. No OS prompt or recording.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
xcrun swiftc -swift-version 6 -strict-concurrency=complete -warnings-as-errors -parse-as-library \
  "$root/skills/swift-SpeechAnalyzer-Framework-Expert/examples/legacy_authorization.swift" \
  "$root/tests/LegacySpeechChecks.swift" -o "$work/check"
python3 -c 'import subprocess, sys; subprocess.run([sys.argv[1]], check=True, timeout=15)' "$work/check"
