import SwiftUI
import ReclaimCore

struct StorageView: View {
    var onQueued: () -> Void = {}
    @Environment(AppState.self) var state
    @AppStorage("storageMapMode") private var modeRaw = StorageMapMode.treemap.rawValue
    @State private var stack: [URL] = [Paths.home]
    @State private var displayedLocation = Paths.home
    @State private var entries: [FolderEntry] = []
    @State private var cache: [String: [FolderEntry]] = [:]
    @State private var pendingTrash: FolderEntry?

    @State private var refresh = UUID()
    @State private var loading = true

    private struct Request: Hashable { let url: URL; let refresh: UUID }
    private var current: URL { stack.last! }
    private var mode: StorageMapMode { StorageMapMode(rawValue: modeRaw) ?? .treemap }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Refined navigation & visualization toolbar
            HStack(spacing: 10) {
                Button("Enclosing folder", systemImage: "chevron.left") {
                    if stack.count > 1 { stack.removeLast() }
                }
                .buttonStyle(.reclaim(.icon))
                .disabled(stack.count == 1)
                .help("Go to parent folder")

                // Pill breadcrumb bar
                ScrollViewReader { reader in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(Array(stack.enumerated()), id: \.offset) { i, url in
                                if i > 0 {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 9, weight: .semibold))
                                        .foregroundStyle(Theme.text3)
                                }
                                let isLast = i == stack.count - 1
                                Button {
                                    stack = Array(stack.prefix(i + 1))
                                } label: {
                                    HStack(spacing: 4) {
                                        if i == 0 {
                                            Image(systemName: "house.fill")
                                                .font(.system(size: 10.5))
                                                .foregroundStyle(isLast ? Theme.accent : Theme.text2)
                                        }
                                        Text(i == 0 ? "Home" : url.lastPathComponent)
                                            .font(uiFont(12.5, isLast ? .semibold : .regular))
                                            .foregroundStyle(isLast ? Color.primary : Theme.text2)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(isLast ? Theme.card : .clear)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .strokeBorder(isLast ? Theme.line : .clear, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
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
                    Text(FS.format(entries.reduce(0) { $0 + max(0, $1.size) }))
                        .font(mono(13, .semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Theme.card, in: Capsule())
                        .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
                        .fixedSize()
                }

                // Treemap / Sunburst mode switcher
                Picker("", selection: $modeRaw) {
                    ForEach(StorageMapMode.allCases) { m in
                        Label(m.rawValue, systemImage: m.symbol).tag(m.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 158)
                .help("Switch between Treemap and Sunburst chart")

                Button("Show in Finder", systemImage: "folder") {
                    reveal(current.path)
                }
                .buttonStyle(.reclaim(.icon))
                .help("Reveal current folder in Finder")

                Button("Rescan", systemImage: "arrow.clockwise") {
                    cache.removeAll()
                    refresh = UUID()
                }
                .buttonStyle(.reclaim(.icon))
                .help("Rescan folder")
                .disabled(loading || state.busy)
            }

            MapArchiveStatus(job: state.archive)
            ProjectSuggestion(entries: displayedLocation == current ? entries : [], onQueued: onQueued)

            if entries.isEmpty && loading {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Measuring \(current == Paths.home ? "Home folder" : current.lastPathComponent)…")
                        .font(uiFont(12.5))
                        .foregroundStyle(Theme.text2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .card()
            } else if entries.isEmpty {
                EmptyCard(symbol: "folder", title: "No items with a known size")
            } else {
                Atlas(
                    location: displayedLocation,
                    entries: entries,
                    mode: mode,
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
