import Speech

// iOS 16+ fallback for an app that still uses SFSpeechRecognizer.
// Supply NSSpeechRecognitionUsageDescription. Create one owner and call
// after a user action on the legacy path. This does not request mic access.
@MainActor
final class LegacySpeechAuthorization {
    typealias Status = SFSpeechRecognizerAuthorizationStatus
    typealias Reply = @Sendable (Status) -> Void

    private let current: () -> Status
    private let request: (@escaping Reply) -> Void
    private var pending: Task<Status, Never>?

    init(
        current: @escaping () -> Status = { SFSpeechRecognizer.authorizationStatus() },
        request: @escaping (@escaping Reply) -> Void = { reply in
            SFSpeechRecognizer.requestAuthorization(reply)
        }
    ) {
        self.current = current
        self.request = request
    }

    func checkAfterUserAction(apply: @MainActor (Status) -> Void) async {
        guard !Task.isCancelled else { return }
        let result = await resolve()
        // Dismissing a screen can cancel its caller, but cannot retract
        // the system prompt or cancel another caller waiting for it.
        guard !Task.isCancelled else { return }
        apply(result)
    }

    private func resolve() async -> Status {
        if let pending { return await pending.value }
        let status = current()
        guard status == .notDetermined else { return status }

        let task = Task { @MainActor [request] in
            await withCheckedContinuation { continuation in
                // The system callback can arrive on a background queue.
                // Only resume here. The caller applies the result on MainActor.
                request { status in continuation.resume(returning: status) }
            }
        }
        pending = task
        let result = await task.value
        pending = nil
        return result
    }
}
