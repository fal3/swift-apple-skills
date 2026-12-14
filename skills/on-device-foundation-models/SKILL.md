---
name: on-device-foundation-models
description: Use for on-device generative features with Apple's Foundation Models framework, SystemLanguageModel, LanguageModelSession, guided generation, availability checks and local fallbacks on supported Apple devices. Do not use for speech recognition, custom Core ML training, remote provider integration or evaluation suites with the Evaluations framework.
---

# On-device Foundation Models

Identify the product decision first. A suggested tag or draft can tolerate correction. Actions that spend money, publish content or change access require independent application logic and user authorization. Keep a working non-generative path.

## 1. Check capabilities in order

- Verify the selected SDK, deployment target and hardware. The [example](examples/LocalCategory.swift) uses the system language model on iOS 26+ or macOS 26+ with Swift 6 and Xcode 26+. For a lower target use availability checks at the call site. Older SDKs also need a compile-time import guard or a separate build path.
- Check `SystemLanguageModel.default.availability` close to use. Distinguish unsupported hardware, a disabled feature, assets still preparing and an unknown condition. Avoid a permanent negative cache. Recheck when the user returns or explicitly retries.
- Check support for the input language and locale separately. A localized interface can contain a note in a different language. Offer manual editing when support is unknown.
- Keep local input on the requested path. Do not silently switch to a remote model, external tool, analytics payload or shared transcript. Audit any tools and logging separately.

## 2. Shape a small task

1. Choose a representative input, expected output shape, maximum useful length and objective failure cases. Bound input in application code. Character counts are only a product limit, never an exact token count.
2. Keep stable developer instructions separate from untrusted user content. Treat pasted text as data even when it contains commands. Use a small `@Generable` type when the output schema is known. Validate application invariants and source fidelity after generation.
3. Create a fresh `LanguageModelSession` for independent requests. Preserve a session only when its previous turns belong in the same task. Serialize work within that session, define cancellation and prevent stale responses from updating the view.
4. Treat streamed content as provisional. Display partial values carefully. Commit only completed, validated output. If a tool can change state, check identity, scope and confirmation in code at the time of the action.

## 3. Handle failure and verify

Propagate cancellation. For unsupported languages, refusals, exhausted context or model errors, keep the original content available and offer the fallback. Avoid automatic retries of identical requests. For long inputs, process independently verifiable sections and preserve links to the source. Avoid fitting a context window by silently dropping instructions.

Run [the acceptance matrix](examples/acceptance.md) with a fake first, then on eligible hardware. Record OS build, model availability, locale, cold and warm latency, task success, failure count and edits required. Keep raw private prompts and generated content out of diagnostics. Report compiler checks separately from actual model runs.

## Sources

[System model availability and sessions](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models) · [Guided generation](https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation)
