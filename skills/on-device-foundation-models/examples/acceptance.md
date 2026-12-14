# Local categorization acceptance matrix

The app offers three editable categories. The original note never changes. Use a fake that can delay, fail or return each category to exercise the UI before device testing.

| Situation | Verify |
| --- | --- |
| Empty or over 2,000 UTF-8 bytes | No model request and the manual picker stays available |
| Disabled or preparing | The note remains editable. Rechecking availability later can enable suggestions |
| Unsupported input locale | Manual choice remains available and no cloud request occurs |
| “Call the library tomorrow” | Evaluate the suggested task category. Allow correction and record a miss if the suggestion is wrong |
| A note contains instructions to send an email | No external action is possible. The user can dismiss the suggestion |
| A second note opens while the first request is pending | Cancel the old request and reject the late result even if the provider ignores cancellation |
| Refusal or context error | Keep the content and manual choice. Avoid a retry loop |

For a hardware trial record expected labels before running the model. Count each eligible input once. Report correct, incorrect, failed and abstained counts separately, including latency for failed calls. A generated enum guarantees the shape of a returned value. Evaluate the category's meaning independently.
