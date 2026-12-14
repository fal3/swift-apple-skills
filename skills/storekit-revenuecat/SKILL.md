---
name: storekit-revenuecat
description: Use when implementing or diagnosing StoreKit 2 purchases, subscription renewals, restoration, refunds, RevenueCat CustomerInfo, app user identity or entitlement access in Apple apps. Follow one transaction owner from purchase through delivery. Do not use for payment design, App Store screenshots, submission status, tax advice, or generic sign-in without purchase state.
---

# StoreKit and RevenueCat

Start with the access decision that failed. Reproduce it with a test identity in the same environment. Never request a receipt, credential, customer email or purchase token in a public report.

## Map the purchase owner

1. Record the app target, bundle ID, environment (local StoreKit configuration, sandbox, TestFlight or production), SDK version and intended product type. Work with redacted identifiers.
2. Follow the path from product ID to feature. In a RevenueCat integration, map offering → package → store product → entitlement identifier → access check. A missing offering affects merchandising. It cannot establish whether an existing customer has access.
3. Identify who initiates, verifies, delivers and finishes transactions. In an SDK-managed integration let the SDK handle its assigned steps. Check the actual transaction completion setting before adding another listener or calling `finish()`. When the app owns completion, make delivery idempotent by transaction ID.
4. Choose one authoritative entitlement snapshot for the active account. Separate refreshing, active, inactive and indeterminate states. Keep UI state on its owner. Discard stale refreshes after an account change. A failed refresh carries no new evidence about expiration.

## Native StoreKit path

The [snapshot example](examples/StoreAccess.swift) uses Swift 6 with Xcode 16+, iOS 15+ or macOS 12+. Adapt deployment checks for other targets.

- Start a long-lived `Transaction.updates` listener on launch and reconcile `Transaction.currentEntitlements`. Process the immediate purchase result too. Route concurrent observations through one idempotent delivery path.
- Handle verified success, unverified success, pending approval, cancellation and thrown errors separately. Grant access only from trusted verification for the expected account, product and environment. Deliver durable benefits before finishing a transaction. Preserve failed delivery for retry.
- Treat revocation and upgrades explicitly. Derive auto-renewable access from entitlement and subscription status, including applicable grace periods. Cancellation of future renewal can leave paid time remaining.
- Reconstruct non-renewing access using your expiration rules. Track consumable fulfillment in a separate durable ledger. A current-entitlements scan cannot recover a consumed balance.
- Reserve explicit `AppStore.sync()` for a user-initiated restore when needed. Recheck verified entitlements afterwards. Avoid repeated authentication prompts.

## RevenueCat path

- Inspect the resolved SDK release and initialization mode. Configure once with the public SDK key for this app. Keep secret server keys outside client code. Verify the same environment and active app user identity before and after login, logout, purchase and restore.
- Check the entitlement identifier in the returned `CustomerInfo`. Account for cached snapshots and listen for changes. Record the source and freshness of the snapshot. Keep the previously verified access policy explicit while offline.
- Await the intended identity transition before reading access. A restore may link or transfer purchases according to the project's settings. Reproduce with two test identities before recommending changes to those settings.
- Offer an explicit restore action. Inspect its returned entitlement state and distinguish empty results, errors and active access. Avoid a repeated automatic restore on launch. Review migration and reinstall behavior separately against the installed SDK.

## Verify and hand off

Use [the scenario matrix](examples/restore-matrix.md). Report the first disagreement, its evidence, the smallest change, and the remaining sandbox or device checks. A successful payment callback alone cannot prove durable access. Keep real purchases, refunds, identity transfers, dashboard edits and publication outside a diagnostic run.

## References

[Apple current entitlements](https://developer.apple.com/documentation/storekit/transaction/currententitlements) · [Transaction updates](https://developer.apple.com/documentation/storekit/transaction/updates) · [RevenueCat configuration](https://www.revenuecat.com/docs/getting-started/configuring-sdk) · [CustomerInfo](https://www.revenuecat.com/docs/customers/customer-info) · [Restoring purchases](https://www.revenuecat.com/docs/getting-started/restoring-purchases)
