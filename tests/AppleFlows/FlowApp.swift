import AVFoundation
import SwiftUI

@main
struct FlowApp: App {
    var body: some Scene {
        WindowGroup {
            if CommandLine.arguments.contains("--recovery") {
                RecoveryFixture()
            } else {
                EditorFixture()
            }
        }
    }
}

private struct RecoveryFixture: View {
    static let message = "The connection closed before your document finished loading. " +
        "Your saved changes are still on this device. Check your connection and try again."
    @State private var phase = RecoveryPanel.Phase.failed(message: message)
    @State private var attempts = 0

    var body: some View {
        VStack {
            RecoveryPanel(phase: phase) {
                guard case .failed = phase else { return }
                phase = .retrying
                attempts += 1
            }
            .dynamicTypeSize(.accessibility5)
            .frame(maxWidth: 340, maxHeight: 390)
            Text("Attempts: \(attempts)")
                .accessibilityIdentifier("fixture.attempts")
        }
        .task(id: attempts) {
            guard phase == .retrying else { return }
            do {
                try await Task.sleep(for: .milliseconds(350))
                phase = attempts == 1 ? .failed(message: Self.message) : .recovered
            } catch { /* Test host dismissed. */ }
        }
    }
}

// Share one test notebook with the real example. Nothing is recorded or downloaded.
private struct EditorFixture: View {
    @State private var notebook = DuoNotebook()
    @State private var clip: URL?
    @State private var pausedItem: AVPlayerItem?
    @State private var expanded = false
    @State private var checks = 0
    @State private var error: String?
    private let resize = CommandLine.arguments.contains("--resize")

    var body: some View {
        VStack {
            HStack {
                if resize {
                    Button(expanded ? "Collapse" : "Expand") { expanded.toggle() }
                        .accessibilityIdentifier("fixture.resize")
                }
                Button("Check media") { checks += 1 }
                    .accessibilityIdentifier("fixture.check")
            }
            if let error {
                Text(error)
            } else if let clip {
                Text(status)
                    .accessibilityIdentifier("fixture.playback")
                let editor = AdaptiveEditor(initialNotebook: notebook, localClip: clip)
                if resize {
                    editor
                        .frame(maxWidth: expanded ? .infinity : 360)
                        .environment(\.horizontalSizeClass, expanded ? .regular : .compact)
                } else {
                    editor
                }
            }
        }
        .task {
            guard clip == nil else { return }
            do {
                let url = try makeSilentClip()
                notebook.prepare(localClip: url)
                guard let player = notebook.player else { throw FixtureError.noPlayer }
                player.isMuted = true
                let position = CMTime(seconds: 3, preferredTimescale: 600)
                guard await player.seek(to: position, toleranceBefore: .zero, toleranceAfter: .zero)
                else { throw FixtureError.seekFailed }
                pausedItem = player.currentItem
                clip = url
            } catch {
                self.error = String(describing: error)
            }
        }
    }

    // Re-read the current item and time when the document or layout changes.
    private var status: String {
        guard let player = notebook.player, let pausedItem,
              player.currentItem === pausedItem, player.rate == 0,
              abs(player.currentTime().seconds - 3) < 0.1 else { return "Playback reset" }
        let mode = resize ? (expanded ? "expanded" : "compact") : "system"
        return "Paused at 3 · \(mode) · \(notebook.selectedDraft == nil ? "list" : "draft") · \(checks)"
    }

    private enum FixtureError: Error { case noPlayer, seekFailed, bufferFailed }

    private func makeSilentClip() throws -> URL {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString + ".caf")
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 8_000, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 64_000),
              let samples = buffer.floatChannelData?[0] else { throw FixtureError.bufferFailed }
        buffer.frameLength = buffer.frameCapacity
        samples.initialize(repeating: 0, count: Int(buffer.frameLength))
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        try file.write(from: buffer)
        return url
    }
}
