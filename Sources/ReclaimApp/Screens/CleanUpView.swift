import SwiftUI
import ReclaimCore

// MARK: - Storage Breakdown Hero Card

struct StorageBreakdown: View {
    let reviewQueue: () -> Void
    @State private var selectedGroup: UsageGroup?
    @Environment(AppState.self) var state
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    private var legend: [UsageGroup] {
        Breakdown.groups + (state.breakdownDone ? [Breakdown.other] : [])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                let measured = state.slices.values.reduce(0, +)
                Counter(bytes: state.measuring ? min(measured, state.disk.used) : state.disk.used, size: 24, fullSizeUnit: true)
                Text("of \(FS.format(state.disk.total)) \(state.measuring ? "measured" : "used")")
                    .font(uiFont(13))
                    .foregroundStyle(Theme.text2)
                Spacer()
                Button(state.measuring ? "Measuring…" : "Rescan", systemImage: "arrow.clockwise") {
                    state.measureBreakdown()
                    state.scan()
                }
                .disabled(state.measuring || state.scanning || state.busy)
                .keyboardShortcut("r", modifiers: .command)
            }

            HStack(spacing: 7) {
                if state.measuring {
                    ProgressView().controlSize(.mini)
                    Text("Calculating").font(uiFont(12, .medium))
                    Text(shortPath(state.measuringPath)).font(mono(11)).foregroundStyle(Theme.text3)
                        .lineLimit(1).truncationMode(.middle)
                } else if let group = legend.first(where: { $0.id == state.hovered }) {
                    Image(systemName: group.symbol).foregroundStyle(Theme.color(group.id))
                    Text(group.name).font(uiFont(12, .medium))
                    let amount = state.bytes(for: group.id)
                    let partial = state.partialGroups.contains(group.id)
                    Text(partial && amount == 0 ? "—" : (partial ? "≥ " : "") + FS.format(amount))
                        .font(mono(11)).foregroundStyle(Theme.text2)
                    ViewThatFits(in: .horizontal) {
                        Text(group.blurb).fixedSize()
                        Text("Click to explore").fixedSize()
                        Color.clear.frame(width: 0)
                    }
                    .font(uiFont(12))
                    .foregroundStyle(Theme.text3)
                } else {
                    Text("\(FS.format(state.disk.free)) available")
                        .font(uiFont(12))
                        .foregroundStyle(Theme.text2)
                }
            }
            .frame(height: 16)

            GeometryReader { proxy in
                let bar = StorageBar(
                    segments: state.segments,
                    capacity: state.disk.total,
                    highlighted: state.hovered,
                    scanning: state.measuring,
                    field: state.field
                )
                ZStack { bar }
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let point):
                            let id = bar.category(at: point.x, width: proxy.size.width)
                            if state.hovered != id { state.hovered = id }
                        case .ended:
                            state.hovered = nil
                        }
                    }
                    .onTapGesture { point in
                        let id = bar.category(at: point.x, width: proxy.size.width)
                        state.hovered = nil
                        selectedGroup = legend.first { $0.id == id }
                    }
            }
            .frame(height: 22)

            LazyVGrid(columns: columns, alignment: .leading, spacing: 4) {
                ForEach(legend) { g in
                    let done = g.id == Breakdown.otherID || state.slicesDone.contains(g.id)
                    Button {
                        state.hovered = nil
                        selectedGroup = g
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Theme.color(g.id))
                                .frame(width: 8, height: 8)
                            Text(g.name)
                                .font(uiFont(12.5))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Spacer(minLength: 4)
                            let amount = state.bytes(for: g.id)
                            let partial = state.partialGroups.contains(g.id)
                            Text(partial && amount == 0 ? "—" : (partial ? "≥ " : "") + FS.format(amount))
                                .font(mono(11.5))
                                .foregroundStyle(done ? Theme.text2 : Theme.text3)
                                .fixedSize()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(state.hovered == g.id ? Theme.color(g.id) : Theme.text3)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(state.hovered == g.id ? Theme.cardHi : .clear)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(g.blurb)
                    .onHover { inside in
                        if inside { state.hovered = g.id } else if state.hovered == g.id { state.hovered = nil }
                    }
                }
            }
            .padding(.horizontal, -6)

            Text(state.partialGroups.isEmpty
                 ? "Storage estimates reflect actual APFS disk usage and may differ slightly from System Settings."
                 : "Some protected folders couldn’t be read. A ≥ means the folder uses at least that much space.")
                .font(uiFont(11))
                .foregroundStyle(Theme.text3)
        }
        .card(padding: 20)
        .sheet(item: $selectedGroup) { group in
            CategoryBrowser(group: group, reviewQueue: reviewQueue)
        }
    }
}

// MARK: - Clean Up Screen

struct CleanUpView: View {
    @Environment(AppState.self) var state

    var body: some View {
        let visible = state.categories.filter { $0.total > 0 }
        let blocked = state.categories.filter { $0.noAccess }
        let safe = visible.filter { $0.safety == .safe }
        let review = visible.filter { $0.safety == .review }

        VStack(spacing: 0) {
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        StorageBreakdown {
                            withAnimation(.snappy) { reader.scrollTo("deleteQueue", anchor: .top) }
                        }
                        if !state.queue.items.isEmpty { QueuedItems().id("deleteQueue") }
                        if state.scanning {
                            Working(status: state.scanStatus)
                        } else if state.lastScan != nil {
                            if visible.isEmpty && blocked.isEmpty && state.queue.items.isEmpty {
                                EmptyCard(symbol: "checkmark.seal", title: "Your Mac looks clean — no safe items to remove")
                            }
                            if !safe.isEmpty {
                                CleanupGroup(categories: safe, review: false)
                            }
                            if !review.isEmpty {
                                CleanupGroup(categories: review, review: true)
                            }
                            if !blocked.isEmpty {
                                HStack(spacing: 12) {
                                    Image(systemName: "lock.fill")
                                        .foregroundStyle(Theme.text2)
                                        .frame(width: 32, height: 32)
                                        .background(Theme.cardHi, in: Circle())
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Limited scan").font(uiFont(13, .semibold))
                                        Text("Full Disk Access is needed to inspect " + blocked.map(\.name).joined(separator: ", ") + ".")
                                            .font(uiFont(12))
                                            .foregroundStyle(Theme.text2)
                                    }
                                    Spacer()
                                }
                                .card(padding: 14)
                            }
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.bottom, 24)
                    .frame(maxWidth: 1080)
                    .frame(maxWidth: .infinity)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    if !state.scanning {
                        ProjectSuggestion(entries: state.oldProjectFolders).padding(.horizontal, 28).padding(.bottom, 8)
                        if !state.queue.items.isEmpty || !visible.isEmpty || state.confirmed("Clean Up") != nil {
                            SelectionSummary()
                        }
                    }
                }
            }
        }
        .onAppear {
            if state.slices.isEmpty && !state.measuring { state.measureBreakdown() }
            if state.lastScan == nil && !state.scanning { state.scan() }
        }
        .onDisappear { state.hovered = nil }
    }
}

// MARK: - Selection Summary Bar

struct SelectionSummary: View {
    @Environment(AppState.self) var state
    @AppStorage("smartRemovals") private var smart = true
    @State private var reviewing = false

    var body: some View {
        let count = state.cleanupSelection.count
        HStack(spacing: 14) {
            Image(systemName: "trash")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.danger)
                .frame(width: 34, height: 34)
                .background(Theme.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(FS.format(state.selectedTotal)).font(uiFont(16, .semibold)).monospacedDigit()
                Text("\(count) \(count == 1 ? "item" : "items") selected")
                    .font(uiFont(12))
                    .foregroundStyle(Theme.text2)
            }
            Spacer()
            if smart && count > 0 && !state.busy {
                Button("Review before Trash", systemImage: "sparkle.magnifyingglass") { reviewing = true }
                    .buttonStyle(.reclaim(.primary, size: .large))
                    .disabled(state.scanning)
            } else {
                HoldButton(
                    title: "Hold to move to Trash",
                    disabled: state.scanning || count == 0 || state.busy,
                    completed: state.confirmed("Clean Up")
                ) {
                    state.cleanSelected()
                }
            }
        }
        .floatingSelection()
        .sheet(isPresented: $reviewing) { QueueReviewSheet() }
    }
}

// MARK: - Cleanup Group & Rows

struct CleanupGroup: View {
    let categories: [CleanCategory]
    let review: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: review ? "exclamationmark.triangle" : "checkmark.shield")
                    .foregroundStyle(review ? Theme.review : Theme.safe)
                Text(review ? "Review before removing" : "Safe to remove")
                    .font(uiFont(14.5, .semibold))
                Spacer()
                Text(FS.format(categories.reduce(0) { $0 + $1.total }))
                    .font(mono(12, .medium))
                    .foregroundStyle(Theme.text2)
            }
            VStack(spacing: 0) {
                ForEach(categories) { category in
                    if category.id != categories.first?.id {
                        Divider().padding(.leading, 16)
                    }
                    CleanRow(category: category)
                }
            }
            .card(padding: 0)
        }
        .padding(.top, 4)
    }
}

struct CleanRow: View {
    @Environment(AppState.self) var state
    let category: CleanCategory
    @State private var expanded = false
    @State private var hovering = false

    private var color: Color { category.safety == .safe ? Theme.accent : Theme.review }
    private var paths: [String] { category.items.map(\.path).filter { !state.queue.overlaps($0) } }
    private var count: Int { paths.filter { state.selected.contains($0) }.count }

    var categoryIcon: String {
        switch category.id {
        case "app-caches": "square.stack.3d.up"
        case "package-caches": "shippingbox"
        case "ios-backups": "iphone"
        case "logs": "doc.text"
        case "editor-caches": "chevron.left.forwardslash.chevron.right"
        case "xcode-derived": "hammer"
        case "simulator-caches": "iphone.gen3"
        case "ai-models": "cpu"
        case let id where ProjectFolder.allCases.contains { $0.categoryID == id }: "hammer"
        default: "folder"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 13) {
                Button {
                    if count == paths.count { state.selected.subtract(paths) } else { state.selected.formUnion(paths) }
                } label: {
                    Check(on: !paths.isEmpty && count == paths.count, mixed: count > 0 && count < paths.count, color: color)
                }
                .buttonStyle(.plain)
                .disabled(paths.isEmpty)
                .accessibilityLabel("Select " + category.name)
                .accessibilityValue("\(count) of \(paths.count) selected")

                Image(systemName: categoryIcon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(color)
                    .frame(width: 34, height: 34)
                    .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(category.name).font(uiFont(13.5, .semibold))
                    Text(category.why)
                        .font(uiFont(11.5))
                        .foregroundStyle(Theme.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 12)

                Text(FS.format(category.total)).font(mono(12.5, .semibold))
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Theme.text3)
                    .rotationEffect(.degrees(expanded ? 90 : 0))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
            .onTapGesture { withAnimation(.snappy(duration: 0.22)) { expanded.toggle() } }

            if expanded {
                Divider()
                VStack(spacing: 0) {
                    ForEach(category.items.prefix(300)) { item in
                        let on = state.selected.contains(item.path)
                        HStack(spacing: 10) {
                            Button {
                                if on { state.selected.remove(item.path) } else { state.selected.insert(item.path) }
                            } label: {
                                Check(on: on, color: color)
                            }
                            .buttonStyle(.plain)
                            .disabled(state.queue.overlaps(item.path))

                            if state.queue.overlaps(item.path) {
                                Text(state.queue.covering(item.path) == nil ? "Partly queued" : "In queue")
                                    .foregroundStyle(Theme.text2)
                                    .font(uiFont(11))
                            }
                            Text(item.name).font(uiFont(12)).lineLimit(1)
                            Text(shortPath((item.path as NSString).deletingLastPathComponent))
                                .font(mono(10.5))
                                .foregroundStyle(Theme.text3)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer()
                            Text(FS.format(item.size)).font(mono(11.5)).foregroundStyle(Theme.text2)
                        }
                        .padding(.vertical, 5)
                        .padding(.horizontal, 44)
                        .contentShape(Rectangle())
                        .contextMenu { PathMenu(path: item.path) }
                    }
                    if category.items.count > 300 {
                        Text("+ \(category.items.count - 300) more")
                            .font(mono(10.5))
                            .foregroundStyle(Theme.text3)
                            .padding(6)
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .background(hovering ? Theme.cardHi : .clear)
        .onHover { inside in
            hovering = inside
            let group = Breakdown.groupID(forCleanCategory: category.id)
            if inside { state.hovered = group }
            else if state.hovered == group { state.hovered = nil }
        }
    }
}
