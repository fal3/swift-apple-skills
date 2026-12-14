# On-device Foundation Models

Use [the workflow](SKILL.md) to design a local generative feature that remains usable without a model. [LocalCategory.swift](examples/LocalCategory.swift) targets iOS 26+ and macOS 26+ with Xcode 26+ in Swift 6 mode. Model execution needs supported hardware, configuration, region and language. The [test matrix](examples/acceptance.md) separates those checks from compile coverage.

Try “Suggest one category for a note on device. Keep manual selection available, handle cancellation and never send content to a server.”

See [activation examples](examples/prompts.md).
