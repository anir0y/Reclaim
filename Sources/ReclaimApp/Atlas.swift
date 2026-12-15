import QuickLook
import ReclaimCore
import SwiftUI

// MARK: - Visualization Mode

enum StorageMapMode: String, CaseIterable, Identifiable {
    case treemap = "Treemap"
    case sunburst = "Sunburst"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .treemap: "square.grid.2x2"
        case .sunburst: "circle.dashed"
        }
    }
}

// MARK: - Treemap Layout Engine

private struct TreemapBlock: Identifiable {
    let index: Int
    let bytes: Int64
    var rect = CGRect.zero
    let id: String

    /// Balanced binary-partition treemap along the longer edge.
    static func layout(_ items: ArraySlice<TreemapBlock>, in bounds: CGRect) -> [TreemapBlock] {
        guard var first = items.first else { return [] }
        if items.count == 1 {
            first.rect = bounds
            return [first]
        }
        let total = items.reduce(0.0) { $0 + Double($1.bytes) }
        guard total > 0 else { return [] }
        var left = 0.0
        var best = Double.infinity
        var cut = items.startIndex
        for i in items.indices.dropLast() {
            left += Double(items[i].bytes)
            let delta = abs(total / 2 - left)
            if delta < best {
                best = delta
                cut = i
            }
        }
        let fraction = items[...cut].reduce(0.0) { $0 + Double($1.bytes) } / total
        let wide = bounds.width >= bounds.height
        let parts = bounds.divided(
            atDistance: fraction * (wide ? bounds.width : bounds.height),
            from: wide ? .minXEdge : .minYEdge
        )
        return layout(items[...cut], in: parts.slice) + layout(items[(cut + 1)...], in: parts.remainder)
    }
}

// MARK: - Sunburst Slice Geometry

private struct SunburstSlice: Identifiable {
    let index: Int
    let id: String
    let name: String
    let bytes: Int64
    let startAngle: Angle
    let endAngle: Angle
    let entry: FolderEntry?
}

private struct RingArc: Shape {
    let startAngle: Angle
    let endAngle: Angle
    let innerRadiusRatio: CGFloat
    let gapRadians: Double

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerR = min(rect.width, rect.height) / 2
        let innerR = outerR * innerRadiusRatio
        let span = endAngle.radians - startAngle.radians
        let pad = min(gapRadians, span * 0.25)
        let s = Angle(radians: startAngle.radians + pad / 2)
        let e = Angle(radians: endAngle.radians - pad / 2)
        guard e.radians > s.radians else { return Path() }

        var p = Path()
        p.addArc(center: center, radius: outerR, startAngle: s, endAngle: e, clockwise: false)
        p.addArc(center: center, radius: innerR, startAngle: e, endAngle: s, clockwise: true)
        p.closeSubpath()
        return p
    }
}

// MARK: - Harmonized Light/Dark Palette

private enum MapPalette {
    static func color(_ index: Int) -> Color {
        guard index >= 0 else {
            return Color.adaptive(light: 0x64748B, dark: 0x94A3B8)
        }
        let colors: [(UInt32, UInt32)] = [
            (0x0D9488, 0x2DD4BF), // Teal
            (0x2563EB, 0x60A5FA), // Blue
            (0x7C3AED, 0xA78BFA), // Violet
            (0xEA580C, 0xFB923C), // Orange
            (0xDB2777, 0xF472B6), // Pink
            (0x16A34A, 0x4ADE80), // Emerald
            (0xD97706, 0xFBBF24), // Amber
            (0x0891B2, 0x22D3EE), // Cyan
            (0x4F46E5, 0x818CF8), // Indigo
        ]
        let pair = colors[index % colors.count]
        return Color.adaptive(light: pair.0, dark: pair.1)
    }
}

// MARK: - Atlas View (Treemap + Sunburst + Inspector List)

struct Atlas: View {
    let location: URL
    let entries: [FolderEntry]
    let mode: StorageMapMode
    let open: (FolderEntry) -> Void
    @Binding var pending: FolderEntry?

    @State private var focus: String?
    @State private var preview: URL?
    @State private var filterText = ""
    @State private var anchor = UnitPoint.center
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let total: Int64

    init(
        location: URL,
        entries: [FolderEntry],
        mode: StorageMapMode = .treemap,
        open: @escaping (FolderEntry) -> Void,
        pending: Binding<FolderEntry?>
    ) {
        self.location = location
        self.entries = entries
        self.mode = mode
        self.open = open
        self._pending = pending
        self.total = entries.reduce(0) { $0 + max(0, $1.size) }
    }

    private var filteredEntries: [(offset: Int, element: FolderEntry)] {
        let indexed = Array(entries.enumerated())
        let q = filterText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return indexed }
        return indexed.filter { $0.element.name.localizedCaseInsensitiveContains(q) }
    }

    private var focusedEntry: FolderEntry? {
        guard let focus else { return nil }
        return entries.first { $0.path == focus }
    }

    private func activate(_ entry: FolderEntry) {
        focus = nil
        if entry.isDirectory {
            open(entry)
        } else {
            preview = URL(fileURLWithPath: entry.path)
        }
    }

    @ViewBuilder
    private func menu(_ e: FolderEntry) -> some View {
        Button(e.isDirectory ? "Open Folder" : "Quick Look") { activate(e) }
        PathMenu(path: e.path, quickCompress: true)
        Divider()
        Button("Move to Trash…", role: .destructive) { pending = e }
            .disabled(e.size < 0 || !Protection.allowed(URL(fileURLWithPath: e.path)))
    }

    // MARK: - Data Slices

    private func treemapBlocks(_ size: CGSize) -> [TreemapBlock] {
        let sum = total
        guard sum > 0 else { return [] }
        var list: [TreemapBlock] = []
        var rest = sum
        for (i, e) in entries.prefix(10).enumerated()
        where e.size > 0 && Double(e.size) >= Double(sum) * 0.015 {
            list.append(TreemapBlock(index: i, bytes: e.size, id: e.path))
            rest -= e.size
        }
        if rest > 0 {
            list.append(TreemapBlock(index: -1, bytes: rest, id: "rest"))
        }
        return TreemapBlock.layout(list[...], in: CGRect(origin: .zero, size: size))
    }

    private func sunburstSlices() -> [SunburstSlice] {
        let sum = total
        guard sum > 0 else { return [] }
        var raw: [(index: Int, id: String, name: String, bytes: Int64, entry: FolderEntry?)] = []
        var rest = sum
        for (i, e) in entries.prefix(10).enumerated()
        where e.size > 0 && Double(e.size) >= Double(sum) * 0.015 {
            raw.append((i, e.path, e.name, e.size, e))
            rest -= e.size
        }
        if rest > 0 {
            raw.append((-1, "rest", "Other items", rest, nil))
        }
        var current = -Double.pi / 2
        return raw.map { item in
            let span = (Double(item.bytes) / Double(sum)) * (2 * Double.pi)
            let slice = SunburstSlice(
                index: item.index,
                id: item.id,
                name: item.name,
                bytes: item.bytes,
                startAngle: Angle(radians: current),
                endAngle: Angle(radians: current + span),
                entry: item.entry
            )
            current += span
            return slice
        }
    }

    // MARK: - Treemap Canvas

    private func treemapView(_ scroll: ScrollViewProxy) -> some View {
        GeometryReader { proxy in
            let tiles = treemapBlocks(proxy.size)
            ZStack {
                ForEach(tiles) { block in
                    treemapTile(block, size: proxy.size, remainder: max(0, tiles.count - 1), scroll: scroll)
                }
                if tiles.isEmpty {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .animation(reduceMotion ? nil : .smooth(duration: 0.30), value: tiles.map(\.bytes))
            .id(location)
            .transition(
                reduceMotion ? .opacity : .asymmetric(
                    insertion: .scale(scale: 0.97, anchor: anchor).combined(with: .opacity),
                    removal: .opacity
                )
            )
            .animation(reduceMotion ? .easeOut(duration: 0.15) : .smooth(duration: 0.34), value: location)
        }
        .padding(10)
        .card(padding: 0)
    }

    private func treemapTile(
        _ block: TreemapBlock,
        size: CGSize,
        remainder: Int,
        scroll: ScrollViewProxy
    ) -> some View {
        let i = block.index
        let entry = entries.indices.contains(i) ? entries[i] : nil
        let name = entry?.name ?? "Other items"
        let rect = block.rect.insetBy(
            dx: min(3.5, block.rect.width / 4),
            dy: min(3.5, block.rect.height / 4)
        )
        let color = MapPalette.color(i)
        let key = block.id
        let hot = focus == key
        let dimmed = focus != nil && !hot
        let pct = Double(block.bytes) / Double(max(total, 1))
        let pctText = pct.formatted(.percent.precision(.fractionLength(1)))
        let isLarge = rect.width > 165 && rect.height > 120
        let isMedium = rect.width > 95 && rect.height > 58

        return Button {
            anchor = UnitPoint(x: rect.midX / max(1, size.width), y: rect.midY / max(1, size.height))
            if let entry {
                activate(entry)
            } else if entries.indices.contains(remainder) {
                withAnimation(.snappy) { scroll.scrollTo(entries[remainder].path, anchor: .top) }
            }
        } label: {
            let shape = RoundedRectangle(cornerRadius: isLarge ? 12 : 9, style: .continuous)
            ZStack(alignment: .topLeading) {
                shape.fill(Theme.card)
                shape.fill(
                    LinearGradient(
                        colors: [
                            color.opacity(hot ? (scheme == .dark ? 0.34 : 0.24) : (scheme == .dark ? 0.20 : 0.14)),
                            color.opacity(hot ? (scheme == .dark ? 0.20 : 0.14) : (scheme == .dark ? 0.10 : 0.07)),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

                if rect.width > 52 && rect.height > 28 {
                    VStack(alignment: .leading, spacing: isLarge ? 6 : 2) {
                        if isLarge {
                            HStack {
                                Image(systemName: entry?.isDirectory == true ? "folder.fill" : (entry == nil ? "square.grid.2x2.fill" : "doc.fill"))
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(color)
                                    .frame(width: 32, height: 32)
                                    .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                Spacer()
                                if entry?.untouchedForAYear == true {
                                    Tag(text: "1y+ old", color: Theme.review)
                                }
                            }
                        }

                        Text(name)
                            .font(uiFont(isLarge ? 16 : (isMedium ? 13 : 11.5), .semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .truncationMode(.tail)

                        if rect.height > 48 {
                            Text(FS.format(block.bytes))
                                .font(mono(isLarge ? 12.5 : 10.5, .medium))
                                .foregroundStyle(Theme.text2)
                                .lineLimit(1)
                        }

                        if isLarge {
                            Spacer(minLength: 4)
                            HStack(alignment: .firstTextBaseline) {
                                Text(pctText)
                                    .font(uiFont(24, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(color)
                                Spacer()
                                if entry?.isDirectory == true {
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(hot ? color : Theme.text3)
                                }
                            }
                        }
                    }
                    .padding(isLarge ? 14 : (isMedium ? 10 : 7))
                }
            }
            .frame(width: max(0, rect.width), height: max(0, rect.height))
            .overlay(
                shape.strokeBorder(
                    color.opacity(hot ? 0.9 : (scheme == .dark ? 0.32 : 0.28)),
                    lineWidth: hot ? 1.8 : 1
                )
            )
            .opacity(dimmed ? 0.55 : 1)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .help("\(name) · \(FS.format(block.bytes)) (\(pctText))")
        .onHover { inside in
            if inside { focus = key } else if hot { focus = nil }
        }
        .contextMenu { if let entry { menu(entry) } }
        .position(x: block.rect.midX, y: block.rect.midY)
        .zIndex(hot ? Double(total) + 1 : Double(block.bytes))
        .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: hot)
    }

    // MARK: - Sunburst Ring View

    private func sunburstView(_ scroll: ScrollViewProxy) -> some View {
        let slices = sunburstSlices()
        let activeSlice = slices.first { $0.id == focus }
        let centerName = focusedEntry?.name ?? activeSlice?.name ?? (location == Paths.home ? "Home" : location.lastPathComponent)
        let centerBytes = focusedEntry?.size ?? activeSlice?.bytes ?? total
        let centerPct: String? = {
            guard let b = focusedEntry?.size ?? activeSlice?.bytes, total > 0 else { return nil }
            return (Double(b) / Double(total)).formatted(.percent.precision(.fractionLength(1)))
        }()

        return VStack(spacing: 16) {
            GeometryReader { geo in
                let side = min(geo.size.width, geo.size.height) - 24
                ZStack {
                    if slices.isEmpty {
                        ProgressView()
                    } else {
                        // Subtle inner track
                        Circle()
                            .stroke(Theme.line, lineWidth: 1)
                            .frame(width: side * 0.54, height: side * 0.54)

                        ForEach(slices) { slice in
                            let color = MapPalette.color(slice.index)
                            let hot = focus == slice.id
                            let dimmed = focus != nil && !hot
                            let arc = RingArc(
                                startAngle: slice.startAngle,
                                endAngle: slice.endAngle,
                                innerRadiusRatio: 0.56,
                                gapRadians: 0.018
                            )
                            arc
                                .fill(color.opacity(hot ? 1 : (dimmed ? 0.35 : 0.86)))
                                .scaleEffect(hot && !reduceMotion ? 1.03 : 1)
                                .shadow(color: hot ? color.opacity(0.35) : .clear, radius: 8)
                                .frame(width: side, height: side)
                                .contentShape(arc)
                                .onHover { inside in
                                    if inside { focus = slice.id } else if focus == slice.id { focus = nil }
                                }
                                .onTapGesture {
                                    if let entry = slice.entry {
                                        activate(entry)
                                    } else if entries.indices.contains(slices.count - 1) {
                                        withAnimation(.snappy) {
                                            scroll.scrollTo(entries[slices.count - 1].path, anchor: .top)
                                        }
                                    }
                                }
                                .contextMenu {
                                    if let entry = slice.entry { menu(entry) }
                                }
                                .help("\(slice.name) · \(FS.format(slice.bytes))")
                                .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: hot)
                        }

                        // Center hub readout
                        VStack(spacing: 4) {
                            Text(centerName)
                                .font(uiFont(14, .semibold))
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .truncationMode(.middle)
                            Text(FS.format(max(0, centerBytes)))
                                .font(mono(18, .bold))
                                .foregroundStyle(.primary)
                                .contentTransition(.numericText())
                            if let centerPct {
                                Tag(text: centerPct, color: activeSlice.map { MapPalette.color($0.index) } ?? Theme.accent)
                            } else {
                                Text("\(entries.count) items")
                                    .font(uiFont(11))
                                    .foregroundStyle(Theme.text3)
                            }
                        }
                        .frame(width: max(80, side * 0.48))
                        .allowsHitTesting(false)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Compact bottom legend strip for top slices
            if !slices.isEmpty {
                HStack(spacing: 12) {
                    ForEach(slices.prefix(5)) { slice in
                        let color = MapPalette.color(slice.index)
                        HStack(spacing: 5) {
                            Circle().fill(color).frame(width: 7, height: 7)
                            Text(slice.name).font(uiFont(11, focus == slice.id ? .semibold : .regular)).lineLimit(1)
                        }
                        .foregroundStyle(focus == slice.id ? .primary : Theme.text2)
                        .onHover { inside in
                            if inside { focus = slice.id } else if focus == slice.id { focus = nil }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
            }
        }
        .card(padding: 8)
    }

    // MARK: - Ranked Inspector List

    private var inspectorList: some View {
        let sum = total
        return VStack(spacing: 0) {
            // Search filter header
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Theme.text3)
                TextField("Filter items…", text: $filterText)
                    .textFieldStyle(.plain)
                    .font(uiFont(12))
                if !filterText.isEmpty {
                    Button {
                        filterText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.text3)
                    }
                    .buttonStyle(.plain)
                }
                Text("\(filteredEntries.count)")
                    .font(mono(10.5, .medium))
                    .foregroundStyle(Theme.text3)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Theme.cardHi, in: Capsule())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)

            Divider()

            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(filteredEntries, id: \.element.path) { i, e in
                        let isTop = i < 10 && Double(e.size) >= Double(max(1, sum)) * 0.015
                        let color = MapPalette.color(isTop ? i : -1)
                        let hot = focus == e.path
                        let share = sum > 0 && e.size > 0 ? Double(e.size) / Double(sum) : 0

                        HStack(spacing: 10) {
                            Image(systemName: e.isDirectory ? "folder.fill" : "doc.fill")
                                .font(.system(size: 13.5))
                                .foregroundStyle(color)
                                .frame(width: 24, height: 24)
                                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))

                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text(e.name)
                                        .font(uiFont(12.5, hot ? .semibold : .medium))
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    if e.untouchedForAYear {
                                        Text("1y+")
                                            .font(mono(9, .semibold))
                                            .foregroundStyle(Theme.review)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 1)
                                            .background(Theme.review.opacity(0.12), in: RoundedRectangle(cornerRadius: 4))
                                    }
                                    Spacer(minLength: 4)
                                    if e.size < 0 {
                                        ProgressView().controlSize(.mini)
                                    } else {
                                        Text(FS.format(e.size))
                                            .font(mono(11.5, .medium))
                                            .foregroundStyle(hot ? .primary : Theme.text2)
                                    }
                                }

                                GeometryReader { g in
                                    Capsule()
                                        .fill(Color.primary.opacity(0.07))
                                        .overlay(alignment: .leading) {
                                            Capsule()
                                                .fill(color)
                                                .frame(width: max(share > 0 ? 3 : 0, g.size.width * share))
                                        }
                                }
                                .frame(height: 3.5)
                            }

                            if hot {
                                HStack(spacing: 4) {
                                    Button {
                                        reveal(e.path)
                                    } label: {
                                        Image(systemName: "folder")
                                            .font(.system(size: 10.5, weight: .medium))
                                            .frame(width: 22, height: 22)
                                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 5))
                                            .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.line))
                                    }
                                    .buttonStyle(.plain)
                                    .help("Show in Finder")

                                    if e.size >= 0 && Protection.allowed(URL(fileURLWithPath: e.path)) {
                                        Button {
                                            pending = e
                                        } label: {
                                            Image(systemName: "trash")
                                                .font(.system(size: 10.5, weight: .medium))
                                                .foregroundStyle(Theme.danger)
                                                .frame(width: 22, height: 22)
                                                .background(Theme.danger.opacity(0.10), in: RoundedRectangle(cornerRadius: 5))
                                        }
                                        .buttonStyle(.plain)
                                        .help("Move to Trash…")
                                    }
                                }
                            } else {
                                Image(systemName: e.isDirectory ? "chevron.right" : "eye")
                                    .foregroundStyle(Theme.text3)
                                    .font(.system(size: 10, weight: .semibold))
                                    .frame(width: 14)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(hot ? color.opacity(scheme == .dark ? 0.16 : 0.10) : .clear)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture { activate(e) }
                        .id(e.path)
                        .help(e.path + (e.untouchedForAYear ? " · Unchanged for over a year" : ""))
                        .onHover { inside in
                            if inside { focus = e.path } else if focus == e.path { focus = nil }
                        }
                        .contextMenu { menu(e) }
                    }
                }
                .padding(6)
            }
        }
        .card(padding: 0)
    }

    // MARK: - Body

    var body: some View {
        ScrollViewReader { scroll in
            GeometryReader { geo in
                let wide = geo.size.width > 760
                let layout = wide
                    ? AnyLayout(HStackLayout(spacing: 14))
                    : AnyLayout(VStackLayout(spacing: 12))
                layout {
                    Group {
                        switch mode {
                        case .treemap: treemapView(scroll)
                        case .sunburst: sunburstView(scroll)
                        }
                    }
                    .frame(height: wide ? nil : geo.size.height * 0.50)

                    inspectorList
                        .id(location)
                        .frame(width: wide ? max(315, geo.size.width * 0.37) : nil)
                }
            }
        }
        .quickLookPreview($preview)
        .onChange(of: location) { _, _ in
            filterText = ""
            focus = nil
        }
    }
}
