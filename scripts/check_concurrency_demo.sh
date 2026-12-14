#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
example="$root/skills/swift-concurrency-migration/examples"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
flags=(-swift-version 6 -strict-concurrency=complete -warnings-as-errors -parse-as-library)
cp "$example/before.swift.txt" "$tmp/before.swift"
if xcrun swiftc "${flags[@]}" -typecheck "$tmp/before.swift" > "$tmp/errors" 2>&1; then
  echo "The teaching example must reproduce the isolation diagnostic." >&2
  exit 1
fi
if ! grep -Eq "(main actor|MainActor).*isolated property 'rows'.*nonisolated" "$tmp/errors"; then
  cat "$tmp/errors" >&2
  exit 1
fi
grep -m1 "isolated property 'rows'" "$tmp/errors"
xcrun swiftc "${flags[@]}" "$example/CancellationDemo.swift" -o "$tmp/demo"
"$tmp/demo"
