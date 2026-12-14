# iPhone Duo design and readiness

A portable skill for making an existing iOS app work well as iPhone Duo opens,
closes, folds, changes orientation, or shares its display with another app.
It covers SwiftUI and UIKit design decisions, with guidance for custom rendering
and embedded cross-platform UI. The skill does not depend on a particular agent,
IDE, MCP server, or command syntax.

Ask your assistant to use `iphone-duo-design`, or attach [SKILL.md](SKILL.md) in
hosts without skill discovery. A representative request is:

> Review our editor for iPhone Duo. Keep our current deployment target, fix
> adaptive-layout issues we can validate now, and report what still needs the
> Duo SDK or hardware.

## What is included

- [Layout and controls](references/layout-and-controls.md): safe areas, vertical
  bars, overflow, fold avoidance, and choice of layout container.
- [Continuity, scenes, and camera](references/continuity-scenes-camera.md): state
  ownership, scene availability, capture direction, and secondary displays.
- [Versions and sources](references/versions-and-sources.md): Apple source
  links, verified API availability, and older-SDK boundaries.
- [Verification matrix](references/verification.md) and
  [readiness report](references/readiness-report.md).
- [Adaptive editor](examples/AdaptiveEditor.swift) and
  [behavioral scenarios](examples/prompts.md).

## Version and validation limits

The editor targets iOS 17 or later with Swift 5.9 and Xcode 15 as its
baseline. See the [version table](references/versions-and-sources.md)
for newer APIs. The repository's separate UI test target uses an iOS 27
simulator. It checks editing and playback across layout changes. Record
whether you exercised rotation, resizing or an actual hinge transition.
Verify camera behavior and physical reach on the intended hardware.

## Try a live edit

Place `AdaptiveEditor()` in a window group. Pass a bundled movie URL to
`AdaptiveEditor(localClip:)` to show one reference clip across that scene's
drafts. The scene owns the player. Opening a second window creates a separate
notebook. Closing the app discards its in-memory state.

With Xcode 16 and iOS 18 or later, the example binds each draft's
[text selection](https://developer.apple.com/documentation/swiftui/textselection)
above the destination. The iOS 17 path keeps edits and navigation while the
system manages the caret. Follow the [live transition exercise](references/verification.md)
to record the behavior on a specific runtime.
