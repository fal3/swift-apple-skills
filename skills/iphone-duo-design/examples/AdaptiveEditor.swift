// Swift 5.9, Xcode 15, iOS 17+. Add AdaptiveEditor() to WindowGroup.
// To try media continuity, pass a local file URL as localClip.
// Each scene owns an in-memory notebook. Persistence is a separate concern.
import AVKit
import Foundation
import Observation
import SwiftUI

@available(iOS 17.0, macOS 14.0, *)
@MainActor
@Observable
final class DuoDraft: Identifiable {
    let id: UUID
    var title: String
    var text: String
    var isFavorite = false

    init(id: UUID = UUID(), title: String, text: String) {
        self.id = id
        self.title = title
        self.text = text
    }
}

@available(iOS 17.0, macOS 14.0, *)
@MainActor
@Observable
final class DuoNotebook {
    let drafts = [
        DuoDraft(title: "Trip notes", text: "Keep these edits while resizing."),
        DuoDraft(title: "Shopping", text: "Coffee, apples")
    ]
    var path: [UUID] = []
    private(set) var player: AVPlayer?
    private var clip: URL?

    var selectedDraft: DuoDraft? {
        drafts.first { $0.id == path.last }
    }

    // The reference clip belongs to the whole notebook. A scene can appear
    // again while the same item is playing or paused at a particular frame.
    func prepare(localClip: URL?) {
        guard localClip != clip, localClip?.isFileURL != false else { return }
        player?.pause()
        clip = localClip
        player = localClip.map { AVPlayer(url: $0) }
    }
}

@available(iOS 17.0, macOS 14.0, *)
@MainActor
struct AdaptiveEditor: View {
    @State private var notebook: DuoNotebook
    private let localClip: URL?

    init(initialNotebook: DuoNotebook? = nil, localClip: URL? = nil) {
        _notebook = State(initialValue: initialNotebook ?? DuoNotebook())
        self.localClip = localClip
    }

    var body: some View {
        editor.task(id: localClip) {
            notebook.prepare(localClip: localClip)
        }
    }

    @ViewBuilder private var editor: some View {
        #if compiler(>=6.0)
        if #available(iOS 18.0, macOS 15.0, *) {
            SelectionAwareNotebook(notebook: notebook)
        } else {
            basicEditor
        }
        #else
        basicEditor
        #endif
    }

    private var basicEditor: some View {
        NotebookLayout(notebook: notebook) { draft in
            @Bindable var draft = draft
            TextField("Draft", text: $draft.text, axis: .vertical)
        }
    }
}

#if compiler(>=6.0)
// Keep the caret or range above the destination. Each selection belongs to
// its own text. Discard it when replacing that text from another source.
@available(iOS 18.0, macOS 15.0, *)
@MainActor
private struct SelectionAwareNotebook: View {
    let notebook: DuoNotebook
    @State private var selections: [UUID: TextSelection] = [:]

    var body: some View {
        NotebookLayout(notebook: notebook) { draft in
            @Bindable var draft = draft
            TextField("Draft", text: $draft.text, selection: $selections[draft.id], axis: .vertical)
        }
    }
}
#endif

@available(iOS 17.0, macOS 14.0, *)
@MainActor
private struct NotebookLayout<Input: View>: View {
    enum Field: Hashable {
        case title(UUID), text(UUID)
    }

    @Bindable var notebook: DuoNotebook
    @ViewBuilder let input: (DuoDraft) -> Input
    @FocusState private var keyboard: Field?
    @AccessibilityFocusState private var assistiveFocus: Field?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack(path: $notebook.path) {
            List(notebook.drafts) { draft in
                NavigationLink(draft.title, value: draft.id)
            }
            .navigationTitle("Drafts")
            .navigationDestination(for: UUID.self) { id in
                if let draft = notebook.drafts.first(where: { $0.id == id }) {
                    detail(for: draft)
                        .id(id) // Only switching documents changes identity.
                }
            }
        }
    }

    private func detail(for draft: DuoDraft) -> some View {
        @Bindable var draft = draft
        return GeometryReader { container in
            // Both panes need room for text and controls. Only change the
            // layout algorithm, so a live editor never moves to a new parent.
            let sideBySide = container.size.width >= 680 && !typeSize.isAccessibilitySize
            let layout = sideBySide
                ? AnyLayout(HStackLayout(alignment: .top, spacing: 20))
                : AnyLayout(VStackLayout(alignment: .leading, spacing: 20))
            ScrollView {
                layout {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Title").font(.headline).accessibilityHidden(true)
                        TextField("Title", text: $draft.title, axis: .vertical)
                            .focused($keyboard, equals: .title(draft.id))
                            .accessibilityFocused($assistiveFocus, equals: .title(draft.id))
                            .accessibilityIdentifier("editor.title")
                        Text("Draft").font(.headline).accessibilityHidden(true)
                        input(draft)
                            .lineLimit(5...)
                            .focused($keyboard, equals: .text(draft.id))
                            .accessibilityFocused($assistiveFocus, equals: .text(draft.id))
                            .accessibilityIdentifier("editor.text")
                    }
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: .infinity)
                    if let player = notebook.player {
                        VideoPlayer(player: player)
                            .aspectRatio(16.0 / 9.0, contentMode: .fit)
                            .frame(maxWidth: .infinity)
                            .accessibilityIdentifier("editor.reference")
                    }
                }
                .padding()
            }
        }
        .navigationTitle(draft.title)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    draft.isFavorite.toggle()
                } label: {
                    Label(
                        draft.isFavorite ? "Remove favorite" : "Add favorite",
                        systemImage: draft.isFavorite ? "star.fill" : "star"
                    )
                }
            }
        }
    }
}
