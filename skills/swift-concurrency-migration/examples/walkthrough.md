# A search that completes after cancellation

Copy [the failing source](before.swift.txt) into a scratch Swift file. Give an agent the following prompt.

> Compile this Swift 6 example with complete concurrency checking. Fix the isolation error while keeping the UI state on the main actor. A cancelled search can still finish after a newer search succeeds. Prove that the late result cannot overwrite the new rows. Use a deterministic test and preserve cancellation for the caller.

## Reproduce the failure

```bash
scratch="$(mktemp -d)"
cp before.swift.txt "$scratch/before.swift"
xcrun swiftc -swift-version 6 -strict-concurrency=complete -parse-as-library -typecheck "$scratch/before.swift"
```

The compiler rejects the assignment to the main actor-isolated property `rows` from a nonisolated context. The type of the rows is already safe to send. Their owner is the issue.

## Make the smallest repair

In [CancellationDemo.swift](CancellationDemo.swift), `refresh` inherits the class's isolation and awaits a separate fetch operation. Check cancellation after the suspension, immediately before committing state. The caller retains the task and cancels it on replacement.

## Prove it

From this example folder with Xcode 16+ selected on macOS, run the following.

```bash
xcrun swiftc -swift-version 6 -strict-concurrency=complete -warnings-as-errors \
  -parse-as-library CancellationDemo.swift -o "$scratch/demo"
"$scratch/demo"
```

Expected output

```text
PASS initial load
PASS cancelled response preserved the latest rows
```

The fake fetch waits until a new request has written its rows and deliberately returns a stale value. Remove the cancellation check in a scratch copy to see the test fail. If the owner permits overlapping requests without cancelling them, add an identity or generation check and test that separate ordering guarantee too.
