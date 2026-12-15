import Speech

@main
struct LegacySpeechChecks {
    @MainActor
    static func main() async {
        typealias Status = LegacySpeechAuthorization.Status
        var status = Status.notDetermined
        var requests = 0
        var reply: LegacySpeechAuthorization.Reply?
        var results: [Status] = []
        let gate = LegacySpeechAuthorization(current: { status }) {
            precondition(reply == nil, "An authorization request was already in flight")
            requests += 1
            reply = $0
        }
        // The fake status stays undetermined until both callers finish.
        // A second prompt fails the test even if the tasks run out of order.
        let first = Task {
            await gate.checkAfterUserAction { result in
                MainActor.preconditionIsolated()
                results.append(result)
            }
        }
        while reply == nil { await Task.yield() }
        guard let finish = reply else { fatalError("No handler was installed") }
        // Queue the reply on this actor. The second caller enters the
        // pending path before it suspends and lets that queued work run.
        let send = Task { @MainActor in
            await Task.detached { finish(.denied) }.value
        }
        await gate.checkAfterUserAction { result in
            MainActor.preconditionIsolated()
            results.append(result)
        }
        await send.value
        await first.value
        precondition(requests == 1 && results == [.denied, .denied])

        // Re-read current status after a Settings change. Never prompt again
        // for an already determined status.
        for value in [Status.denied, .restricted, .authorized] {
            status = value
            await gate.checkAfterUserAction { results.append($0) }
            precondition(results.last == value && requests == 1)
        }
        print("PASS background reply, shared request, denial, restriction and Settings change")

        status = .notDetermined
        reply = nil
        let dismissed = Task {
            await gate.checkAfterUserAction { _ in fatalError("Updated a dismissed screen") }
        }
        while reply == nil { await Task.yield() }
        dismissed.cancel()
        reply?(.authorized)
        await dismissed.value
        precondition(requests == 2 && results.count == 5)
        let cancelled = Task { @MainActor in
            await gate.checkAfterUserAction { _ in fatalError("Updated a cancelled screen") }
        }
        cancelled.cancel()
        await cancelled.value
        precondition(requests == 2)
        print("PASS cancellation suppresses a stale UI update")
    }
}
