# StoreKit and RevenueCat

Trace why a user has paid yet a feature remains locked. Start with [the workflow](SKILL.md) and the [restore and lifecycle scenarios](examples/restore-matrix.md). The [native snapshot](examples/StoreAccess.swift) covers non-consumables and auto-renewables using Swift 6, Xcode 16+, iOS 15+ or macOS 12+. It requires no third-party SDK. Match the RevenueCat guidance to the version and transaction owner in your app.

Try “A restore returned success after account switching. Identify where access first disagrees with ownership and design a two-account regression test.”

See [activation examples](examples/prompts.md).
