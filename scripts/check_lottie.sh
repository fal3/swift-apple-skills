#!/usr/bin/env bash
# Compare the adjacent binary releases pinned by airbnb/lottie-spm.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
example="$root/skills/ios-animation-graphics-skill/examples/example_lottie_animation.swift"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
sdk="$(xcrun --sdk iphonesimulator --show-sdk-path)"
target="$(uname -m)-apple-ios15.0-simulator"

check_version() {
  local version="$1" sha="$2" archive="$work/$1.zip" dir="$work/$1"
  curl --fail --silent --show-error --location --proto '=https' --retry 2 --max-time 120 \
    "https://github.com/airbnb/lottie-ios/releases/download/$version/Lottie.xcframework.zip" -o "$archive"
  echo "$sha  $archive" | shasum -a 256 -c -
  unzip -q "$archive" -d "$dir"
  if xcrun swiftc -typecheck -parse-as-library -swift-version 6 -strict-concurrency=complete \
      -warnings-as-errors -target "$target" -sdk "$sdk" -module-cache-path "$dir/cache" \
      -F "$dir/Lottie.xcframework/ios-arm64_x86_64-simulator" "$example" >"$dir/log" 2>&1; then
    if [[ "$version" == 4.3.1 ]]; then
      echo "Expected the playback API to be unavailable in $version. Recheck the documented minimum." >&2
      return 1
    fi
    echo "PASS Lottie $version [$target]"
  elif [[ "$version" == 4.3.1 ]] && grep -Eiq "has no member 'paused'" "$dir/log"; then
    echo "EXPECTED Lottie $version lacks .paused"
  else
    cat "$dir/log" >&2
    return 1
  fi
}

# SHA-256 from https://github.com/airbnb/lottie-spm/blob/<version>/Package.swift
check_version 4.3.1 730e72bd0c7cce97c6cf3f6f9dce523bf8cd2ea35236549a78cbafcc133f7435
check_version 4.3.2 216eb42e7480e40381967b1502748d1fd37dcbd87660233efe7c374ab0c217df
