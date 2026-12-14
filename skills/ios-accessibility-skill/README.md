# iOS Accessibility Skill

Implementation and review guidance for VoiceOver, Voice Control, Switch Control, Full Keyboard Access, Dynamic Type, visual and motion settings, media alternatives, cognitive accessibility, and Assistive Access.

## When it applies

Use it for iOS/iPadOS accessibility work. Do not activate it for generic visual styling with no accessibility question.

## Compatibility

Examples use Xcode 15, Swift 5.9, and iOS/iPadOS 17. The skill calls out newer availability: the Assistive Access environment value starts at iOS 18, while the dedicated SwiftUI scene is an iOS 26 API.

## Contents

- [Skill guidance](SKILL.md)
- [VoiceOver example](examples/example_voiceover.swift)
- [Dynamic Type example](examples/example_dynamic_type.swift)
- [Recovery panel](examples/RecoveryPanel.swift) with scrollable actions, a stable heading and focus recovery
- [Prompt scenarios](examples/prompts.md)

## Validation

Start with Accessibility Inspector. UI tests can check individual actions
and the order of VoiceOver utterances. Try the entire flow on a device to
judge whether it makes sense and focus returns where a person expects.

To try the recovery panel, start with `.failed(message:)`. Set the phase to
`.retrying` when the button fires. Publish a new failure or `.recovered`
when the operation finishes. Keep that operation in the parent so a resize
cannot submit it again. Test at the largest size in a narrow window and
confirm that a second attempt can succeed after the first fails.

## Official resources

- [Accessibility for Apple platforms](https://developer.apple.com/accessibility/)
- [SwiftUI accessibility](https://developer.apple.com/documentation/swiftui/accessibility)
- [Human Interface Guidelines: Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility)
