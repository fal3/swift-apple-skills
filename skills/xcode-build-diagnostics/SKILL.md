---
name: xcode-build-diagnostics
description: Use when Xcode or xcodebuild fails to resolve a scheme, platform, package, build setting, linker input, signing identity or destination, or when a CI build fails with exit code 65. Interpret xcresult evidence and reproduce project or toolchain failures. Do not use for isolated Swift 6 actor diagnostics, runtime profiling, device crash analysis or App Store review decisions.
---

# Xcode build diagnostics

Preserve the original failure before changing the build. A top-level exit code such as 65 covers many causes. Find the earliest actionable error in the failing target, then demonstrate that a narrow change removes it.

## Capture a comparable build

1. Record Git revision and local edits, selected developer directory, Xcode build number, SDK, architecture, scheme, action, configuration and destination. Compare failing and passing environments side by side. A successful simulator build leaves archive signing untested.
2. Identify the repository's intended entry point. Open a dependency-managed workspace when the project requires it. Check shared scheme visibility in a fresh checkout. Keep the original lockfiles and resolution mode.
3. Prefer an existing log or result bundle. When a rebuild is needed, use the same invocation and a fresh result path. Confirm the repository and its build scripts are trusted. Builds can run custom scripts, resolve dependencies or use credentials.
4. Capture the unfiltered exit status. If piping through a formatter, enable pipeline failure propagation or inspect the original command independently. Review only relevant excerpts and remove personal paths, tokens and provisioning details.

[Inspect a result bundle](examples/read-results.md) before cleaning caches. The commands there use Xcode 16+ structured summaries. Check the installed tool's help for supported subcommands and schemas.

## Classify the first failing phase

| Evidence | Next controlled experiment |
| --- | --- |
| Scheme or destination missing | Compare the explicit container's scheme list and destinations against the invocation. Check shared schemes and the installed runtime. |
| Package cannot resolve | Compare the selected toolchain, package identity, resolved revisions and network or authorization error. Reproduce with the committed lockfile before considering a dependency change. |
| Module unavailable | Locate the importing target. Inspect package product linkage, membership, conditional compilation, platform support and any earlier dependency failure. |
| Swift compile diagnostic | Isolate the first source location. Record language mode, isolation settings and generated sources. Use a focused migration workflow for actor errors. |
| Undefined or duplicate symbols | Identify the owning product and architecture in the link command. Check linkage, duplicate target membership and binary slices. |
| Run script failed | Inspect the first failing command, declared inputs and outputs, executable path and sandbox diagnostics. Avoid disabling sandboxing globally. |
| Signing or archive mismatch | Compare target-specific bundle IDs, capabilities, team, provisioning and export method, including extensions. Verify on the intended distribution path without changing account settings. |

## Verify the cause

Use local, command-scoped settings for a single comparison. If a stale cache is plausible, build in a new derived-data directory while keeping the old evidence. A successful clean build alone leaves the cause unresolved. Avoid deleting global caches, resetting all packages or changing signing settings to make an unrelated build pass.

Re-run the original failing action, then the nearest dependent target or test. Report the exact observation that changed, command status, toolchain, revision and remaining differences. If CI alone fails, keep the local result and CI result separate.

[Apple command-line build guidance](https://developer.apple.com/library/archive/technotes/tn2339/_index.html) · [Build settings](https://developer.apple.com/documentation/xcode/build-settings-reference) · [Test results](https://developer.apple.com/documentation/xcode/running-tests-and-interpreting-results)
