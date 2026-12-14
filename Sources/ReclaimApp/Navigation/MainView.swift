import SwiftUI
import ReclaimCore

enum Tool: String, CaseIterable, Identifiable {
    case cleanUp = "Clean Up"
    case smart = "Smart Cleanup"
    case apps = "Uninstall Apps"
    case large = "Large Files"
    case duplicates = "Duplicates"
    case storage = "Storage Map"
    case compress = "Compress"
    case archives = "Archives"
    case history = "Recently Removed"
    case settings = "Settings"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .cleanUp: "sparkles"
        case .smart: "wand.and.stars"
        case .apps: "app.badge"
        case .large: "externaldrive.badge.exclamationmark"
        case .duplicates: "square.on.square"
        case .storage: "square.grid.2x2"
        case .compress: "archivebox"
        case .archives: "doc.zipper"
        case .history: "clock.arrow.circlepath"
        case .settings: "gearshape"
        }
    }
}

// MARK: - Shared Helpers

func reveal(_ path: String) {
    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
}

func shortPath(_ path: String) -> String {
    let home = Paths.home.path
    return path.hasPrefix(home) ? "~" + path.dropFirst(home.count) : path
}

func relative(_ date: Date?) -> String {
    guard let d = date else { return "—" }
    return d.formatted(.relative(presentation: .named))
}

struct PathMenu: View {
    @Environment(AppState.self) var state
    let path: String
    var quickCompress = false

    var body: some View {
        let unavailable = state.busy || NeverTouch.shared.isExcluded(path)
        Button("Show in Finder") { reveal(path) }
        if let managed = ManagedInstall.identify(path) {
            Button("Uninstall in \(managed.launcher.name)…") { state.uninstallInLauncher(managed) }
        }
        if quickCompress {
            Divider()
            Button("Compress") { state.archive.compressInPlace(URL(fileURLWithPath: path), state: state) }
                .disabled(unavailable)
        }
        Button(quickCompress ? "Compression options…" : "Compress with 7-Zip…") {
            state.archiveRequest = URL(fileURLWithPath: path)
        }.disabled(unavailable)
        if quickCompress { Divider() }
        Button("Never Touch This") { state.neverTouch(path) }
    }
}

struct PageActions<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        HStack { Spacer(); content }
    }
}

struct Working: View {
    let status: String
    var body: some View {
        HStack(spacing: 10) {
            ProgressView().controlSize(.small)
            Text(status)
                .font(mono(11.5))
                .foregroundStyle(Theme.text2)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .frame(maxWidth: .infinity, minHeight: 160)
    }
}

struct EmptyCard: View {
    let symbol: String
    var title: String? = nil
    var button: String? = nil
    var action: () -> Void = {}
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 28, weight: .light)).foregroundStyle(Theme.text2)
            if let title { Text(title).font(uiFont(14, .medium)).foregroundStyle(.primary) }
            if let button { Button(button, systemImage: "magnifyingglass", action: action) }
        }
        .frame(maxWidth: .infinity, minHeight: 220)
        .card()
    }
}

struct PillStat: View {
    let value: String
    var body: some View {
        Text(value)
            .font(uiFont(14, .semibold))
            .monospacedDigit()
            .contentTransition(.numericText())
            .animation(.snappy, value: value)
    }
}

// MARK: - Main Window

struct MainView: View {
    @Environment(AppState.self) var state
    @State private var tool: Tool?
    @ObservedObject private var updates = UpdateController.shared

    init(initialTool: Tool = .cleanUp) {
        _tool = State(initialValue: initialTool)
    }

    var body: some View {
        HStack(spacing: 0) {
            SidebarView(tool: $tool)
                .frame(width: 224)
                .background(Theme.sidebar)

            Divider()

            VStack(spacing: 0) {
                headerBar
                contentView
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Theme.bg)
            .overlay(alignment: .top) {
                Toast().padding(.top, 10)
            }
        }
        .tint(Theme.accent)
        .reclaimControls()
        .navigationTitle("")
        .sheet(item: $updates.offer) { UpdateSheet(release: $0) }
        .onChange(of: state.archiveRequest) { _, source in
            if let source {
                state.archive.select(source)
                state.archiveRequest = nil
                tool = .compress
            }
        }
        .onChange(of: state.route, initial: true) { _, route in
            switch route {
            case .smart(let urls)?:
                tool = .smart
                state.smart.scan(urls)
            case .uninstall(let path)?:
                tool = .apps
                if let path {
                    if state.uninstaller.loaded { state.uninstaller.open(path) } else { state.uninstaller.load(select: path) }
                }
            case nil: return
            }
            state.route = nil
        }
        .onChange(of: state.showSettings, initial: true) { _, requested in
            if requested {
                tool = .settings
                state.showSettings = false
            }
        }
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            Text((tool ?? .cleanUp).rawValue)
                .font(uiFont(22, .semibold))
                .tracking(-0.4)
            Spacer()
            if (tool ?? .cleanUp) == .cleanUp, let date = state.lastScan, !state.scanning {
                Text("Last scan " + date.formatted(date: .omitted, time: .shortened))
                    .font(uiFont(12))
                    .foregroundStyle(Theme.text2)
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 16)
        .padding(.bottom, 14)
    }

    @ViewBuilder
    private var contentView: some View {
        switch tool ?? .cleanUp {
        case .cleanUp: CleanUpView()
        case .smart: SmartCleanupView()
        case .apps: UninstallerView()
        case .large: LargeFilesView()
        case .duplicates: DuplicatesView()
        case .storage: StorageView { tool = .cleanUp }
        case .compress: CompressView(job: state.archive)
        case .archives: ArchivesView { tool = .compress }
        case .history: HistoryView()
        case .settings: SettingsView()
        }
    }
}

// MARK: - Action Toast

struct Toast: View {
    @Environment(AppState.self) var state
    var body: some View {
        if let b = state.banner {
            HStack(spacing: 12) {
                Circle()
                    .fill(b.isError ? Theme.review : Theme.safe)
                    .frame(width: 8, height: 8)
                Text(b.message)
                    .font(uiFont(12.5, .medium))
                    .lineLimit(2)
                let trashed = b.entries.filter { $0.trashPath != nil }
                if let date = state.confirmed("Toast") {
                    HoldButton(title: "Deleted", permanent: true, width: 168, disabled: true, completed: date) {}
                } else if !trashed.isEmpty {
                    Button("Put Back", systemImage: "arrow.uturn.backward") { state.putBack(trashed) }
                    HoldButton(title: "Hold to delete", permanent: true, width: 168, disabled: state.busy) {
                        state.purge(trashed, fromToast: true)
                    }
                }
                Button("Close", systemImage: "xmark") { state.banner = nil }
                    .buttonStyle(.reclaim(.icon, size: .small))
            }
            .padding(.leading, 16)
            .padding(.trailing, 10)
            .padding(.vertical, 8)
            .glassCapsule()
            .transition(.move(edge: .top).combined(with: .opacity))
            .id(b.id)
        }
    }
}
