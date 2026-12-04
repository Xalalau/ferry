import Observation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct MessageRow: View {
    let message: MessagePayload
    let active: Bool
    let image: UIImage??
    let loadImage: () async -> Void
    let previewMemory: LinkPreviewMemory
    let loadPreview: (String) async throws -> LinkPreviewPayload
    let loadFile: () async -> TransferFile?
    let playback: AttachmentPlayback
    let playbackTicket: @MainActor () async throws -> URL
    let recalling: Bool
    let recall: () async -> Void
    let favorite: Bool
    let setFavorite: (Bool) async -> Void
    /// The star this row shows; the only one a confirmed "Remove favorite" may clear.
    let removal: FavoriteRemoval?
    /// Clears the star only if the confirmed removal still applies.
    let confirmRemoval: (FavoriteRemoval) async -> Void
    let edit: (MessagePayload, String) async throws -> Void
    let selection: MessageSelection
    var history: HistoryRowActions?
    var inBatch = false
    var highlighted = false
    /// The session reads the plain feed of a server without paged history: no Edit, no Favorite, links stay
    /// addresses and media stays files to save, because that server has none of those routes.
    var plainFeed = false
    /// Shared server switch; Address only remains an additional local opt-out.
    var linkPreviews = false
    /// Where a tap may start the player when it differs from `active`: transient in-app chrome over the
    /// list (menus, the navigation menu, popovers, confirmation dialogs) doesn't disable Play.
    var playerActive: Bool?
    /// The chat's one-shot reply buttons under a live connector menu; nil elsewhere.
    var reply: ReplyMenu?
    /// Tags available in the open timeline that this message carries, in catalog order.
    var tagPills: [TagInfo] = []
    /// The chat menu's `Tags` submenu; nil in Search, Favorites and the filter, or without tags on the server.
    var tagMenu: TagMenuContext?
    /// The chat menu's `Reply`; nil where a reply cannot start (results lists, files queued, older server).
    var startReply: (() -> Void)?
    var prefs = LocalPreferences()
    @Environment(\.openGallery) private var gallery
    @Environment(\.selectText) private var selectText
    @State private var saving = FileSave()
    @State private var editing: MessagePayload?
    @State private var starring = false
    @State private var confirmingRemoval: FavoriteRemoval?
    @State private var revealImage = false
    @State private var confirmingRecall = false
    @State private var copied = false
    @State private var imageVisible = false
    /// The selection checkbox's side, which the metadata line keeps as its height in both modes.
    @ScaledMetric(relativeTo: .callout) private var checkSide: CGFloat = 20

    private var isImage: Bool { message.file?.canPreview == true }
    private var presentingSheet: Bool { editing != nil || saving.document != nil }

    private var mine: Bool { message.isCurrentDevice }

    private var showingImage: Bool { isImage && (prefs.autoImages || revealImage) }
    private var tile: Bool {
        if case .some(.none) = image { return false }
        return inBatch && showingImage
    }

    /// A decoded image shown in a single row fills its bubble without padding.
    private var bareImage: Bool {
        if showingImage, case .some(.some) = image { return true }
        return false
    }

    // Every body sits in the shared bubble: leading for other senders, trailing for this device.
    // Members of a file group sit in the group's bubble instead.
    var body: some View {
        VStack(alignment: mine ? .trailing : .leading, spacing: 6) {
            if !inBatch {
                // The checkbox takes room only while selecting; the line keeps its height, so bubbles do not move.
                HStack(spacing: 5) {
                    // Pills sit on the inner side of the time, toward the middle of the chat.
                    if mine && prefs.tags { TagPills(tags: tagPills) }
                    MessageMetadata(message: message)
                    if !mine && prefs.tags { TagPills(tags: tagPills) }
                    if selection.active { checkmark }
                }.frame(minHeight: checkSide)
                .accessibilityElement(children: .combine).accessibilityActions { actions }
            }
            Group {
                if let text = message.text {
                    // One body: the quote sits above the reply inside the same bubble.
                    VStack(alignment: .leading, spacing: 6) {
                        if let quote = message.replyTo { ReplyQuoteBlock(ref: quote) }
                        let linked = previewMemory.linked(text, previews: linkPreviews && prefs.linkCards && !plainFeed, videos: prefs.autoYouTubeThumbnails)
                        LinkedChatText(linked: linked, mine: mine, message: message, memory: previewMemory,
                                       active: active && !recalling, loadPreview: loadPreview)
                            .id(message.editSequence)
                    }
                } else if let file = message.file {
                    attachment(file)
                }
            }
            .font(prefs.textSize.font)
            .modifier(RowBubble(mine: mine, enabled: !inBatch, padded: !bareImage))
            .modifier(GroupFileCard(enabled: inBatch && !tile))
            if let reply { ReplyKeyboard(menu: reply) }
            if let history {
                HStack {
                    if favorite && prefs.favorites && history.removeFavorite == nil { Image(systemName: "star.fill").accessibilityLabel("Favorite") }
                    Button("Go to message", action: history.locate)
                    if history.removeFavorite != nil {
                        Button("Remove favorite", systemImage: "star.fill") { confirmingRemoval = removal }
                            .labelStyle(.iconOnly).disabled(recalling || removal == nil)
                    }
                }.font(.caption).buttonStyle(.borderless).disabled(history.busy)
            } else if favorite && prefs.favorites { Image(systemName: "star.fill").font(.caption).accessibilityLabel("Favorite") }
            if copied { Text("Copied").font(.caption) }
            if saving.busy { ProgressView("Downloading…").font(.caption) }
            if let error = selection.failures[message.id] { Text(error).font(.caption).foregroundStyle(.red) }
            if let tagMenu {
                if tagMenu.pending { Text("Updating tags…").font(.caption) }
                if let failure = tagMenu.failure { Text(failure).font(.caption).foregroundStyle(.red) }
            }
        }
        .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
        .background(highlighted ? Color.accentColor.opacity(0.1) : .clear, in: .rect(cornerRadius: 12))
        .contentShape(.rect)
        .contextMenu { if !selection.active && history == nil { timelineActions(tags: true) } }
        .accessibilityElement(children: .contain)
        .accessibilityActions { if !selection.active { actions } }
        .allowsHitTesting(!selection.active).accessibilityHidden(selection.active)
        .overlay(alignment: .topTrailing) {
            if selection.active && tile {
                batchChoice.background(.regularMaterial, in: .capsule).allowsHitTesting(false)
            }
        }
        .overlay {
            if selection.active {
                Button { selection.toggle(message.id) } label: { Color.clear.contentShape(.rect) }
                    .buttonStyle(.plain).disabled(selection.busy)
                    .accessibilityLabel("Select \(message.file?.name ?? message.text ?? "message") from \(message.senderName)")
                    .accessibilityAddTraits(selection.selected.contains(message.id) ? .isSelected : [])
                    .accessibilityValue(selection.failures[message.id] ?? "")
            }
        }
        .modifier(FileSavePresentation(save: saving))
        .confirmationDialog("Delete this message from all devices?", isPresented: $confirmingRecall, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { Task { await recall() } }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Copies and downloads already saved will remain.")
        }
        // Same copy as the Web. Cancel leaves the star; a changed star or a vanished row makes the
        // confirmation a no-op. Like menus, this dialog covers nothing and never ends playback.
        .confirmationDialog("Remove from favorites?", isPresented: removingFavorite, titleVisibility: .visible,
                            presenting: confirmingRemoval) { decision in
            Button("Remove favorite", role: .destructive) {
                starring = true
                Task { await confirmRemoval(decision); starring = false }
            }
            Button("Cancel", role: .cancel) { }
        } message: { _ in
            Text("The star will be removed for all devices. The message will stay in the timeline.")
        }
        .onChange(of: prefs.autoImages) { revealImage = false }
        .sheet(item: $editing) { original in EditMessageView(original: original, save: edit) }
        .preference(key: MessageCoverKey.self, value: editing != nil || saving.document != nil || confirmingRecall)
        // Without the play bar, an edit sheet or save picker replaces the list: end the one shared player.
        .onChange(of: presentingSheet) { _, sheet in if sheet && !prefs.playBar { playback.stop() } }
        .layoutValue(key: BatchImageTile.self, value: tile)
    }


    private var removingFavorite: Binding<Bool> {
        Binding(get: { confirmingRemoval != nil }, set: { if !$0 { confirmingRemoval = nil } })
    }

    private var checkmark: some View {
        Image(systemName: selection.selected.contains(message.id) ? "checkmark.square.fill" : "square")
            .font(.callout).foregroundStyle(Color.accentColor).frame(width: 20, height: checkSide).accessibilityHidden(true)
    }

    private var batchChoice: some View {
        HStack(spacing: 4) { MessageTime(message: message); checkmark }
            .font(.caption).padding(4).accessibilityHidden(true)
    }

    @ViewBuilder private func attachment(_ file: FileInfo) -> some View {
        if showingImage {
            switch image {
            case .some(.some(let decoded)):
                // The originating view owns the gallery over the images it lists.
                Button { gallery?.open(message.id) } label: {
                    if inBatch {
                        Color.clear.aspectRatio(1, contentMode: .fit)
                            .overlay { Image(uiImage: decoded).resizable().scaledToFill() }.clipped()
                    } else {
                        Image(uiImage: decoded).resizable().scaledToFit().frame(maxWidth: 260, maxHeight: 320)
                    }
                }.buttonStyle(.plain).clipShape(.rect(cornerRadius: inBatch ? 8 : 18))
                    .accessibilityIdentifier("message-image").accessibilityLabel("Preview \(file.name)")
                    .accessibilityActions { actions }
            case .some(.none):
                Text("Preview unavailable").font(.caption).foregroundStyle(.secondary)
                fileButton(file)
            case .none:
                RoundedRectangle(cornerRadius: 12).fill(.quaternary)
                    .aspectRatio(inBatch ? 1 : 1.5, contentMode: .fit).frame(maxWidth: inBatch ? .infinity : 176)
                    .overlay { ProgressView() }.accessibilityLabel("Loading \(file.name)")
                    .onScrollVisibilityChange(threshold: 0.01) { imageVisible = $0 }
                    .task(id: active && imageVisible) { if active && imageVisible { await loadImage() } }
            }
        } else if let kind = file.playbackKind, prefs.inlineMedia, !plainFeed {
            let symbol = kind == .audio ? "music.note" : "film"
            let playable = (playerActive ?? active) && !selection.active && !recalling
            if prefs.compactMedia {
                // Play sits at the trailing end of the media bar, over the slot the bar keeps free for it.
                AttachmentPlayer(playback: playback, messageID: message.id, name: file.name, kind: kind,
                                 active: playable, ticket: playbackTicket, message: message, bar: { control in
                    AnyView(fileButton(file, symbol: symbol, reserving: true).overlay(alignment: .trailing) { control })
                })
            } else {
                // Compact media controls off in Settings: the layout from before acd05e8, taken from git history,
                // with Play as its own button under the file bar.
                VStack(alignment: .leading, spacing: 6) {
                    fileButton(file, symbol: symbol)
                    AttachmentPlayer(playback: playback, messageID: message.id, name: file.name, kind: kind,
                                     active: playable, ticket: playbackTicket, message: message)
                }
            }
        } else if let kind = file.playbackKind {
            // Inline audio and video off in Settings, or a plain feed server (its downloads cannot be streamed):
            // only the file row, which saves, like any other file.
            fileButton(file, symbol: kind == .audio ? "music.note" : "film")
        } else { fileButton(file) }
    }

    /// `reserving`: keep the trailing slot free for the media bar's Play control.
    private func fileButton(_ file: FileInfo, symbol: String = "doc.fill", reserving: Bool = false) -> some View {
        let preview = isImage && !showingImage && !saving.busy
        return Button {
            if preview { revealImage = true } else { saving.toggle(load: loadFile) }
        } label: {
            FileCard(file: file, symbol: preview ? "photo" : symbol) {
                if inBatch && selection.active { batchChoice }
                if reserving { Color.clear.frame(width: 40, height: 40).accessibilityHidden(true) }
            }
        }.buttonStyle(.plain)
            .accessibilityHint(preview ? "Preview image" : saving.busy ? "Cancel download" : "Save original file")
            .accessibilityActions { actions }
    }

    @ViewBuilder private var actions: some View {
        if history == nil { timelineActions(tags: false) }
    }

    /// `tags`: the context menu's `Tags` submenu, which accessibility actions leave out.
    @ViewBuilder private func timelineActions(tags: Bool) -> some View {
        if let startReply {
            Button("Reply", systemImage: "arrowshape.turn.up.left", action: startReply).accessibilityIdentifier("reply-message")
        }
        if let text = message.text {
            if !plainFeed { Button("Edit", systemImage: "pencil") { editing = message }.accessibilityIdentifier("edit-message") }
            Button("Copy", systemImage: "square.on.square") { copy(text) }.accessibilityIdentifier("copy-message")
            // A long press opens this menu, so part of the text is selected in a sheet instead of in the bubble.
            if let selectText, SelectText.offered(message, selecting: selection.active) != nil {
                Button("Select text", systemImage: "text.cursor") { selectText.open(message.id) }
                    .accessibilityIdentifier("select-text")
            }
        }
        if message.file != nil {
            if isImage && !showingImage {
                Button("Preview image", systemImage: "photo") { revealImage = true }
            } else if case .some(.some(_)) = image, let gallery {
                Button("View image", systemImage: "photo") { gallery.open(message.id) }
            }
            Button(saving.busy ? "Cancel download" : "Save original file", systemImage: "square.and.arrow.down") {
                saving.toggle(load: loadFile)
            }.accessibilityIdentifier("save-file")
        }
        if prefs.favorites && !plainFeed {
            Button(favorite ? "Remove favorite" : "Favorite", systemImage: favorite ? "star.slash" : "star") {
                // Adding needs no confirmation; removing a shared star asks first.
                if favorite { confirmingRemoval = removal; return }
                starring = true
                Task { await setFavorite(true); starring = false }
            }.disabled(starring).accessibilityIdentifier("favorite-message")
        }
        if tags, prefs.tags, let tagMenu { TagsSubmenu(context: tagMenu) }
        Button(recalling ? "Deleting…" : "Delete", systemImage: "trash", role: .destructive) { confirmingRecall = true }
            .disabled(recalling).accessibilityIdentifier("recall-message")
    }

    /// The only place Ferry writes the pasteboard. Nothing here runs without a
    /// tap, so there is no foreground check, no permission prompt and no state
    /// to keep in sync with the timeline.
    private func copy(_ text: String) {
        UIPasteboard.general.string = text
        withAnimation { copied = true }
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation { copied = false }
        }
    }
}

extension MessageRow {
    // All three surfaces bind the same live data, preview requests and file-saving behavior.
    // `playable` (nil: same as `visible`) lets a surface keep players running under transient chrome
    // that still pauses image and link-preview reads. Background and the local lock end both.
    init(model: AppModel, message: MessagePayload, visible: Bool, playable: Bool? = nil, selection: MessageSelection,
         inBatch: Bool, highlighted: Bool = false, history: HistoryRowActions? = nil) {
        let foreground = model.isActive && !model.localLock.locked
        let removal = model.favoriteRemoval(for: message)
        self.init(message: message, active: visible && foreground,
                  image: model.images[message.id], loadImage: { await model.loadImage(for: message) },
                  previewMemory: model.previewMemory, loadPreview: { [session = model.sessionID] url in try await model.linkPreview(for: message, url: url, session: session) },
                  loadFile: { await model.fileForSaving(message) }, playback: model.playback,
                  playbackTicket: { [session = model.sessionID] in try await model.playbackURL(for: message, session: session) },
                  recalling: model.retracting.contains(message.id),
                  recall: { await model.retract(message) }, favorite: removal != nil,
                  setFavorite: { await model.favorite(message, value: $0) }, removal: removal,
                  confirmRemoval: { confirmed in
                      if let remove = history?.removeFavorite { remove(confirmed) }
                      else { await model.confirmRemoval(confirmed, of: message) }
                  },
                  edit: { try await model.edit($0, text: $1) },
                  selection: selection, history: history, inBatch: inBatch, highlighted: highlighted,
                  plainFeed: model.plainFeed, linkPreviews: model.linkPreviews, playerActive: playable.map { $0 && foreground },
                  reply: history == nil ? model.replyMenu(for: message) : nil,
                  tagPills: model.tags.shown(message, in: model.timeline.id),
                  tagMenu: history == nil ? TagMenuContext(model: model, members: [message], key: message.id) : nil,
                  startReply: history == nil && model.canReply(to: message) ? { model.startReply(to: message) } : nil)
    }
}

private struct EditMessageView: View {
    let original: MessagePayload
    let save: (MessagePayload, String) async throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var errorText = ""
    @State private var busy = false

    init(original: MessagePayload, save: @escaping (MessagePayload, String) async throws -> Void) {
        self.original = original
        self.save = save
        _text = State(initialValue: original.text ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                TextEditor(text: $text).frame(minHeight: 120).disabled(busy)
                if !errorText.isEmpty { Text(errorText).foregroundStyle(.red) }
                if text.utf8.count > 65536 { Text("Text exceeds 65,536 UTF-8 bytes.").foregroundStyle(.red) }
            }
            .navigationTitle("Edit message")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        busy = true
                        Task {
                            defer { busy = false }
                            do { try await save(original, text); dismiss() }
                            catch { errorText = error.localizedDescription }
                        }
                    }.disabled(busy || text == original.text || text.utf8.count > 65536 || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }.interactiveDismissDisabled(busy)
    }
}

private struct FileCard<Trailing: View>: View {
    let file: FileInfo
    let symbol: String
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).foregroundStyle(.cyan)
            VStack(alignment: .leading, spacing: 2) {
                Text(file.name).font(.body.weight(.medium)).lineLimit(1)
                    .accessibilityIdentifier("message-file-name")
                Text(ByteCountFormatter.string(fromByteCount: file.size, countStyle: .file))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            trailing()
        }
    }
}

/// A file inside a group (its bar and player together; image tiles excepted) is a card of its own on the
/// group's bubble: the plain background colour, a step from both bubble fills (white on the light ones, black under
/// the dark ones), so each file reads apart from the group. A single row's bubble is its card instead.
private struct GroupFileCard: ViewModifier {
    let enabled: Bool
    func body(content: Content) -> some View {
        if enabled {
            VStack(alignment: .leading, spacing: 6) { content }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemBackground), in: .rect(cornerRadius: 12))
        } else { content }
    }
}

/// The shared bubble for a single row; a group member is laid out by its group.
private struct RowBubble: ViewModifier {
    let mine: Bool
    let enabled: Bool
    let padded: Bool
    func body(content: Content) -> some View {
        if enabled { content.messageBubble(mine: mine, padded: padded) } else { content }
    }
}

@MainActor @Observable final class FileSave {
    var document: TransferFile?
    private var fetch: Task<Void, Never>?
    var busy: Bool { fetch != nil }

    func toggle(load: @escaping () async -> TransferFile?) {
        if let fetch { fetch.cancel(); return }
        fetch = Task {
            defer { fetch = nil }
            if let file = await load(), !Task.isCancelled { document = file }
        }
    }
    func cancel() { fetch?.cancel(); document = nil }
}

// Present from the owning row/viewer, not from an ephemeral menu button.
struct FileSavePresentation: ViewModifier {
    @Bindable var save: FileSave
    @Environment(\.scenePhase) private var scenePhase
    func body(content: Content) -> some View {
        content.onDisappear { save.cancel() }
            .onChange(of: scenePhase) { _, phase in if phase == .background { save.cancel() } }
            .sheet(item: $save.document) { file in DocumentSavePicker(file: file) { _ in save.document = nil } }
    }
}

struct SaveControl: View {
    let name: String
    let load: () async -> TransferFile?
    @State private var save = FileSave()
    var body: some View {
        Button(save.busy ? "Cancel download" : "Save", systemImage: "square.and.arrow.down") { save.toggle(load: load) }
            .labelStyle(.titleOnly).font(.caption).buttonStyle(.plain)
            .accessibilityLabel(save.busy ? "Cancel download of \(name)" : "Save \(name)")
            .accessibilityIdentifier("save-file").modifier(FileSavePresentation(save: save))
    }
}

struct DocumentSavePicker: UIViewControllerRepresentable {
    let file: TransferFile
    /// Large temporary ZIPs can move into place without requiring a second copy.
    var move = false
    /// True only when the system picker reports an exported copy or move.
    let finish: (_ saved: Bool) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(finish) }
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forExporting: [file.url], asCopy: !move)
        picker.delegate = context.coordinator; return picker
    }
    func updateUIViewController(_ picker: UIDocumentPickerViewController, context: Context) {}
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let finish: (Bool) -> Void
        init(_ finish: @escaping (Bool) -> Void) { self.finish = finish }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finish(false) }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { finish(!urls.isEmpty) }
    }
}
