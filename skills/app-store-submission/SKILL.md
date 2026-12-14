---
name: app-store-submission
description: Use for preparing an Apple App Store Connect submission or responding to App Review. Reconcile build identity, release metadata, review access, screenshots, privacy disclosures, export questions and version release options. Do not use for implementing in-app purchases, fixing compilation, writing a marketing campaign or making legal determinations.
---

# App Store submission

Treat submission readiness as a comparison between a particular build, what users see and the current App Store Connect record. Identify whether the request is a readiness review, a response draft, a submission or a release. A draft leaves external state unchanged. Keep each irreversible step within the requested scope.

## Establish the build

1. Capture platform, bundle ID, marketing version, build number, Git revision and intended storefronts. Match the archive, processed build and version record. Confirm the intended build is selected. Record exact processing and review states.
2. Check the current Apple upload requirements for that platform and the selected Xcode toolchain. Record dates for time-sensitive requirements. Avoid inferring eligibility from a successful local build.
3. Separate the app version from related items such as subscriptions, in-app purchases and events. Check which items belong in this submission, including any first-time purchase review. Preserve unrelated drafts and approved assets.

## Review what ships

- **Product page.** Compare each required locale's name, description, release notes, support URL, privacy URL, screenshots and previews to the chosen build. Check current slot requirements for supported device families. Remove unreleased claims, test data containing personal information and inaccessible links.
- **Reviewer access.** Walk from a clean install to each important feature. Cover account setup, restricted content, special hardware, region and subscription prerequisites. Provide a functional review path and explain non-obvious controls. Keep live credentials in the designated protected fields only. Avoid credentials in source control or public reports.
- **Privacy.** Compare observed flows, linked SDKs, collected data, tracking, permissions, account deletion where applicable, privacy manifests and required-reason API declarations with the proposed answers. Check whether an optional cloud feature changes data handling. Treat a manifest, a permission description and the product-page disclosures as separate artifacts.
- **Declarations.** Collect evidence for encryption, age rating, rights and regional questions. Flag unresolved choices for the responsible owner. Avoid inferring a compliance answer from a dependency name or previous version.
- **Operational checks.** Verify production services needed by review, crash-free launch on supported devices, restore and offline behavior, and an accessible contact route. Check current agreements and account notices without accepting them on the user's behalf.

## Hand off or submit

Use the [sample record](examples/readiness.md) to give every required check a status, evidence and next action. Unverified required fields remain blockers. Make the release option explicit. A manual release requires a later action after approval. Check whether a phased rollout applies separately.

Where submission is authorized, inspect the final list of items before sending it. Read the server state afterwards. Distinguish a processed build, a draft added for review, a sent submission, an approved version and actual storefront availability. Stop on an unexpected build or item, a new agreement, or an unresolved declaration.

For a rejection, keep the exact guideline reference and reproduce the reviewer path with the rejected build. Compare the smallest corrected path, include verification details and state if a new binary is required. Keep the response factual and label it as a draft until sent.

## Current sources

[Submit an app](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app) · [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) · [Manage app privacy](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy) · [Privacy manifests](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files) · [Release options](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/select-an-app-store-version-release-option/)
