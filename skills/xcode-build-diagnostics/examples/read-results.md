# Read the build result before changing settings

From this directory, set `result` to the path of a local, trusted result bundle. Check the selected toolchain and its supported schema.

```bash
xcode-select -p
xcodebuild -version
xcrun xcresulttool help get build-results
xcrun xcresulttool get build-results --schema
```

Read the structured summary locally. Use a fresh private output file if you need to retain the full JSON. The reader strips file URL prefixes down to a basename. Messages can still contain sensitive text.

```bash
set -o pipefail
xcrun xcresulttool get build-results --path "$result" | python3 summarize_build.py
```

The reader exits 0 for a successful build with no reported errors, 1 for other build outcomes and 2 for malformed or unsupported input. The first listed issue may be a consequence of another target's failure. Compare its timestamp and phase with the original log. For tests, also inspect `xcrun xcresulttool get test-results summary --path "$result"` and the individual test failures.

## Two failures with the same exit code

A small Swift package under Xcode 27.3 exposed a shared scheme named `DiagnosticCase-Package`.

1. Asking for `DiagnosticCase` returned 65 with only a generic result summary. The unfiltered log said the scheme was missing. Running `xcodebuild -list -json` from the package directory revealed the correct name.
2. Choosing that scheme also returned 65. This time the first issue identified a Swift compiler error in `Example.swift`. The source assigned `"mismatch"` to an `Int`.
3. Giving the constant the intended integer value and keeping the same scheme and destination returned a successful build with zero errors.

For a workspace, use `xcodebuild -list -json -workspace Example.xcworkspace` and `xcodebuild -workspace Example.xcworkspace -scheme Example -showdestinations` with the actual names. The commands may resolve packages. Check whether the scheme is shared before regenerating the project.
