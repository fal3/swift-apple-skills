# SDK availability and fallbacks

The examples use App Intents APIs available in Xcode 26.6. For newer schema macros, execution modes, or testing frameworks, verify the declaration in the selected SDK and its availability on each target platform. Use the release status of that SDK to identify preview APIs.

Check the minimum OS independently. For example, `UndoableIntent` starts at iOS 26. Keep an ordinary intent for supported earlier releases and test both paths.

Apple opened the [Siri AI developer preview](https://developer.apple.com/news/?id=gdk2umrf) in the 27.3 betas. To evaluate the preview, choose one existing App Intent and check whether a supported device resolves the entity and completes the action from a spoken request. Verify the same action through Shortcuts on the shipping OS.

Fallbacks for earlier systems:

- Keep ordinary `AppIntent`/`AppEntity`/`AppEnum` conformances and explicit queries.
- Keep `AppShortcutsProvider` for zero-setup discovery.
- Test domain services directly and call `perform()` with injected fakes where practical.
- Preserve URL/NSUserActivity routing on systems without the chosen continuation API.

`if #available(iOS 27, *)` handles runtime selection only after code compiles with an SDK that declares the symbol. It cannot make a stable Xcode 26 compiler accept an unknown API.
