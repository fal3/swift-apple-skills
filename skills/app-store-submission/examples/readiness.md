# Example readiness review

Fictional iOS app, version 2.1, build 82. The request is to assess readiness and draft notes. The operator has selected manual release.

| Check | Observed evidence | Decision and next step |
| --- | --- | --- |
| Build | Archive and processed upload say 82. The version record selects 81. | Block. Confirm the intended build and select 82 before review. |
| Locales | English and French screenshots match the tested screens. The French support link redirects to a login. | Block. Provide a working public support URL and check it signed out. |
| Review access | A clean install opens a workspace selector. The sample workspace works offline. | Pass for the sample path. Test any required gated features with the designated review account. |
| Privacy | Build 82 adds optional remote export. Existing answers predate the feature. | Unknown. Inventory the payload, destination, retention and SDKs with the owner. |
| Export questions | No evidence supplied for this build. | Unknown. Request the responsible owner's determination. |
| Release | Manual release is selected. | Record the post-approval owner. No release action is authorized by a readiness review. |

**Decision — hold.** No item was sent to review. Repeat the product and review path checks against the selected build once the blockers are cleared.

## Draft review notes

Open the app and choose **Explore Sample Workspace**. Select the sample note, tap **Export**, then choose **Save on Device**. This route works offline. To test optional remote export, use the review access provided in the designated account fields and select **Remote Export**.

Before using this draft, confirm every named control and account path on the submitted binary. Never include an actual sign-in secret in this example.

## Rejection response template

- Identify the rejected build, platform and guideline.
- Describe the observed result on a clean install and the precise path that reproduced it.
- Give the corrected build or metadata change and the steps a reviewer can use to verify it.
- State remaining prerequisites or ask a narrowly scoped question if the behavior could not be reproduced.
