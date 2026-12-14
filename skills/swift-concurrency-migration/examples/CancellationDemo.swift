// Swift 6. The UI owns the rows, the caller owns the task.
@MainActor
final class SearchResults {
    private(set) var rows: [String] = []

    func refresh(fetch: @Sendable () async throws -> [String]) async throws {
        let incoming = try await fetch()
        try Task.checkCancellation()
        rows = incoming
    }
}

// A test double that finishes even if its caller has been cancelled.
// Wait for the request to suspend before cancelling, without relying on timing.
private actor DelayedResponse {
    private var pending: CheckedContinuation<[String], Never>?
    private var started: CheckedContinuation<Void, Never>?

    func fetch() async -> [String] {
        await withCheckedContinuation { continuation in
            pending = continuation
            started?.resume()
            started = nil
        }
    }

    func waitForRequest() async {
        if pending == nil {
            await withCheckedContinuation { started = $0 }
        }
    }

    func finish() {
        precondition(pending != nil)
        pending?.resume(returning: ["stale"])
        pending = nil
    }
}

@main
private struct CancellationDemo {
    @MainActor
    static func main() async throws {
        let results = SearchResults()
        try await results.refresh { ["original"] }
        precondition(results.rows == ["original"])
        print("PASS initial load")

        let response = DelayedResponse()
        let request = Task {
            try await results.refresh { await response.fetch() }
        }
        await response.waitForRequest()
        request.cancel()
        try await results.refresh { ["latest"] }
        await response.finish()
        do {
            try await request.value
            fatalError("Cancelled fetch returned success")
        } catch is CancellationError {
            precondition(results.rows == ["latest"])
            print("PASS cancelled response preserved the latest rows")
        }
    }
}
