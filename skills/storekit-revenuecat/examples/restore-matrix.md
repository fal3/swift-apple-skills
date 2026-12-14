# Restore and lifecycle scenarios

Use synthetic accounts A and B. In this fixture the monthly product `example.monthly` maps to the `premium` entitlement. A has verified access. B starts without it. Record the selected environment and transfer policy before starting.

| Exercise | Expected evidence |
| --- | --- |
| Load an empty offering for A | The paywall can show an error while A keeps verified access |
| Hold a purchase pending | No access is granted until a verified approval arrives |
| Deliver the same approved transaction twice | One benefit and one durable delivery record |
| Interrupt delivery before finishing | Relaunch completes the pending delivery once |
| Begin a refresh for A, switch to B, then release A's response | B never inherits A's view state |
| Explicitly restore on B | Match the configured transfer policy and inspect the returned entitlement for the active identity |
| Disconnect during restore | An actionable retry appears without inventing an expiration or a successful restore |
| Disable renewal with paid time remaining | Access continues for the verified entitlement period |
| Refund or revoke the last eligible product | The next verified snapshot removes the feature |
| Deliver an unverified result | No new benefit is delivered. The UI offers recovery |

For one concrete failure, suppose the returned active entitlement keys contain `premium` but the paywall asks for `example.monthly`. Reproduce the mismatch in a fake CustomerInfo adapter, repair the entitlement lookup, and keep a negative case for an empty active set. No second purchase is needed.

Use local StoreKit configuration for deterministic native flows. Independently verify receipt processing, account behavior and sandbox products with the configured integration before claiming end-to-end coverage.
