# SpeechAnalyzer Framework Expert

Use this skill for Apple’s stable SpeechAnalyzer-generation transcription APIs.

## Baseline

- Xcode 26 or newer.
- iOS 26, macOS 26, visionOS 26, or tvOS 26 for SpeechAnalyzer and SpeechTranscriber.
- No watchOS support.
- DictationTranscriber is unavailable on tvOS and watchOS.
- Live microphone example: iOS 26 only.

The examples are type-checked on Xcode 26.6 and Xcode 27.2. When adopting capture or conversion helpers from a newer SDK, isolate declarations that older build tools cannot resolve, add the relevant `#available` runtime gate, and retain the OS 26 transcription path; an older compiler cannot resolve unknown symbols hidden only by `#available`.

## Correct API model

1. Check device availability and resolve an equivalent supported locale.
2. Reserve the locale through `AssetInventory`.
3. Install required assets.
4. Guard the optional compatible audio format.
5. Analyze input and consume `SpeechTranscriber.Result` values.
6. Read `result.text` (`AttributedString`) and `result.isFinal`.
7. Finalize or cancel analysis, await result work, and release reservations created by the feature.

`AssetInstallationRequest.progress` is Foundation `Progress`, not an async sequence. The stable SDK has no `SpeechTranscriber.allocate(locale:)`, `SpeechTranscriptionResult`, or `result.transcription` API.

## Included examples

- `basic_setup.swift`: scoped preparation and reservation ownership.
- `locale_manager.swift`: locale equivalence, install progress, and release.
- `error_handling.swift`: typed failures and result accumulation.
- `file_transcription.swift`: structured finite-file analysis.
- `live_transcription.swift` + `buffer_converter.swift`: iOS permissions, audio session, capture, conversion, result task, and teardown.
- [Legacy authorization](examples/legacy_authorization.swift) for a migration that keeps the iOS 16 recognizer. This example compiles separately from the OS 26 pipeline.

## Choose the engine before requesting permission

| Task | Permission and scope |
| --- | --- |
| Repair an iOS 16 app that keeps `SFSpeechRecognizer` | Stay on the existing recognizer. Check its speech authorization, usage description and callback queue. |
| Analyze an existing audio file with SpeechAnalyzer | No microphone or legacy speech prompt is needed for this path. |
| Transcribe live microphone input with SpeechAnalyzer | Supply `NSMicrophoneUsageDescription` and ask for recording permission. Coordinate `AVAudioSession` with other audio features. |
| Migrate an app that still runs on earlier releases | Gate the analyzer by OS and device support. Preserve `NSSpeechRecognitionUsageDescription` for the legacy recognizer and request speech authorization when that path runs. Live capture still requires microphone permission. |

See [Apple’s permission guide](https://developer.apple.com/documentation/speech/asking-permission-to-use-speech-recognition) and [the legacy authorization callback](https://developer.apple.com/documentation/speech/sfspeechrecognizer/requestauthorization%28_%3A%29).

On the legacy path, keep one `LegacySpeechAuthorization` owner. Call
`await gate.checkAfterUserAction { status in … }` from a task the screen
can cancel. Start recognition only for `.authorized`. Explain denial and
restriction separately. Recheck the status on the next user action after
a Settings change. Cancelling a screen suppresses its result handler but
cannot dismiss a system permission sheet that is already visible.

Resources: [SpeechAnalyzer](https://developer.apple.com/documentation/speech/speechanalyzer), [SpeechTranscriber](https://developer.apple.com/documentation/speech/speechtranscriber), and [AssetInventory](https://developer.apple.com/documentation/speech/assetinventory).
