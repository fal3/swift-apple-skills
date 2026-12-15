import SwiftUI

/// iOS 17+. The caller owns the operation. Set .retrying synchronously
/// when the user activates Retry, then publish its terminal state.
struct RecoveryPanel: View {
    enum Phase: Equatable {
        case failed(message: String)
        case retrying
        case recovered

        var heading: LocalizedStringKey {
            switch self {
            case .failed: "Couldn’t load the document"
            case .retrying: "Trying again"
            case .recovered: "Document loaded"
            }
        }
    }

    let phase: Phase
    let retry: () -> Void

    private enum Target: Hashable { case heading, explanation, retry }
    @AccessibilityFocusState(for: .voiceOver) private var focus: Target?
    @State private var requestedRetry = false

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(phase.heading)
                        .font(.title2.bold())
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($focus, equals: .heading)
                        .accessibilityIdentifier("recovery.heading")
                        .id(Target.heading)

                    if case let .failed(message) = phase {
                        Text(message)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityFocused($focus, equals: .explanation)
                            .accessibilityIdentifier("recovery.explanation")

                        Button {
                            requestedRetry = true
                            retry()
                        } label: {
                            Text("Retry")
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityFocused($focus, equals: .retry)
                        .accessibilityIdentifier("recovery.retry")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .onChange(of: phase) { _, current in
                guard requestedRetry, current != .retrying else { return }
                requestedRetry = false
                reader.scrollTo(Target.heading, anchor: .top)
                focus = .heading
            }
        }
    }
}
