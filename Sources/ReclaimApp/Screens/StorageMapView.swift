import SwiftUI
import ReclaimCore

struct StorageView: View {
    var onQueued: () -> Void = {}
    @Environment(AppState.self) var state
    @State private var stack: [URL] = [Paths.home]
    @State private var displayedLocation = Paths.home
    @State private var entries: [FolderEntry] = []
    @State private var cache: [String: [FolderEntry]] = [:]
    @State private var pendingTrash: FolderEntry?

    @State private var refresh = UUID()
    @State private var loading = true

    private struct Request: Hashable { let url: URL; let refresh: UUID }
    private var current: URL { stack.last! }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Button("Enclosing folder", systemImage: "arrow.left") {
                    if stack.count > 1 { stack.removeLast() }
                }
                .buttonStyle(.reclaim(.icon))
                .disabled(stack.count == 1)
                .help("Enclosing folder")

                ScrollViewReader { reader in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(stack.enumerated()), id: \.offset) { i, url in
                                if i > 0 {
                                    Image(systemName: "chevron.right")
                                        .font(.caption2)
                                        .foregroundStyle(Theme.text3)
                                }
                                Button(i == 0 ? "Home" : url.lastPathComponent) {
                                    stack = Array(stack.prefix(i + 1))
                                }
                                .buttonStyle(.reclaim(.plain))
                                .font(uiFont(13, i == stack.count - 1 ? .semibold : .regular))
                                .foregroundStyle(i == stack.count - 1 ? .primary : Theme.text2)
                                .id(i)
                            }
                        }
                    }
                    .onChange(of: stack) {
                        withAnimation(.snappy) { reader.scrollTo(stack.count - 1, anchor: .trailing) }
                    }
                }

                if loading { ProgressView().controlSize(.small) }
                if displayedLocation == current {
                    Counter(bytes: entries.reduce(0) { $0 + max(0, $1.size) }, size: 18).fixedSize()
                }
                Button("Rescan", systemImage: "arrow.clockwise") {
                    cache.removeAll()
                    refresh = UUID()
                }
                .disabled(loading || state.busy)
            }

            MapArchiveStatus(job: state.archive)
            ProjectSuggestion(entries: displayedLocation == current ? entries : [], onQueued: onQueued)

            if entries.isEmpty && loading {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if entries.isEmpty {
                EmptyCard(symbol: "folder", title: "No items with a known size")
            } else {
                Atlas(
                    location: displayedLocation,
                    entries: entries,
                    open: { stack.append(URL(fileURLWithPath: $0.path)) },
                    pending: $pendingTrash
                )
                .allowsHitTesting(displayedLocation == current)
                .accessibilityHidden(displayedLocation != current)
            }
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 24)
        .task(id: Request(url: current, refresh: refresh)) { await load(current, revision: refresh) }
        .onChange(of: state.busy) { _, busy in if !busy { cache.removeAll(); refresh = UUID() } }
        .confirmationDialog(
            "Move \(pendingTrash?.name ?? "") (\(FS.format(pendingTrash?.size ?? 0))) to the Trash?",
            isPresented: Binding(get: { pendingTrash != nil }, set: { if !$0 { pendingTrash = nil } })
        ) {
            Button("Move to Trash", role: .destructive) {
                if let e = pendingTrash {
                    state.trash([(e.path, e.size)], source: "Storage Map")
                }
            }
        }
    }

    @MainActor private func load(_ url: URL, revision: UUID) async {
        if let cached = cache[url.path] {
            displayedLocation = url
            entries = cached
            loading = false
            return
        }
        loading = true
        var latest: [FolderEntry] = []
        for await snapshot in Storage.snapshots(url) {
            guard !Task.isCancelled, current == url, refresh == revision else { return }
            latest = snapshot
            if !entries.isEmpty && !snapshot.contains(where: { $0.size > 0 }) { continue }
            displayedLocation = url
            entries = snapshot
        }
        guard !Task.isCancelled, current == url, refresh == revision else { return }
        displayedLocation = url
        entries = latest
        cache[url.path] = latest
        loading = false
    }
}
