import SwiftUI
import ReclaimCore

struct Batch: Identifiable {
    let entries: [HistoryEntry]
    var id: UUID { entries[0].id }
    var date: Date { entries[0].date }
    var source: String { entries[0].source }
    var total: Int64 { entries.reduce(0) { $0 + $1.size } }
}

func batches(_ history: [HistoryEntry]) -> [Batch] {
    var out: [[HistoryEntry]] = []
    for e in history {
        if let last = out.last?.last, last.source == e.source, abs(last.date.timeIntervalSince(e.date)) < 3 {
            out[out.count - 1].append(e)
        } else {
            out.append([e])
        }
    }
    return out.map(Batch.init)
}

struct HistoryView: View {
    @Environment(AppState.self) var state

    var body: some View {
        let trashed = state.trashedByReclaim
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if !trashed.isEmpty || state.confirmed("History") != nil {
                    HStack(spacing: 16) {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Theme.danger)
                            .frame(width: 38, height: 38)
                            .background(Theme.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Counter(bytes: trashed.reduce(0) { $0 + $1.size }, size: 22)
                            Text("\(trashed.count) in Trash  ·  \(batches(trashed).count) sessions")
                                .font(uiFont(12))
                                .foregroundStyle(Theme.text2)
                        }
                        Spacer()
                        HoldButton(
                            title: "Hold to delete forever",
                            permanent: true,
                            width: 240,
                            disabled: state.busy || trashed.isEmpty,
                            completed: state.confirmed("History")
                        ) {
                            state.purge(trashed)
                        }
                    }
                    .card()
                }

                if state.history.isEmpty {
                    ScanStart(
                        kind: .history,
                        title: "No recent removals",
                        detail: "Items moved to the Trash by Reclaim appear here so you can restore them anytime."
                    )
                    .frame(minHeight: 400)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        let list = batches(state.history)
                        ForEach(Array(list.enumerated()), id: \.element.id) { i, b in
                            if i == 0 || !Calendar.current.isDate(b.date, inSameDayAs: list[i - 1].date) {
                                SectionLabel(
                                    title: Calendar.current.isDateInToday(b.date)
                                        ? "Today"
                                        : b.date.formatted(date: .abbreviated, time: .omitted)
                                )
                                .padding(.bottom, 12)
                            }
                            TimelineRow(batch: b, isLast: i == list.count - 1)
                        }
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
            .frame(maxWidth: 980)
            .frame(maxWidth: .infinity)
        }
        .onAppear { state.history = History.load() }
    }
}

struct TimelineRow: View {
    @Environment(AppState.self) var state
    let batch: Batch
    let isLast: Bool
    @State private var expanded = false

    var body: some View {
        let color = Theme.color(forSource: batch.source)
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Image(systemName: batch.source == "Duplicates" ? "square.on.square" : batch.source == "Large Files" ? "doc.zipper" : batch.source == "Storage Map" ? "square.grid.2x2" : "sparkles")
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 30, height: 30)
                    .foregroundStyle(color)
                    .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                if !isLast {
                    Rectangle().fill(Theme.line).frame(width: 1).padding(.top, 4)
                }
            }
            .frame(width: 30)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(FS.format(batch.total)).font(uiFont(13.5, .semibold))
                    Tag(text: batch.source, color: color)
                    Text(batch.date.formatted(date: .omitted, time: .shortened))
                        .font(mono(11))
                        .foregroundStyle(Theme.text2)
                    Spacer()
                    if batch.entries.count > 1 {
                        Button("Restore session", systemImage: "arrow.uturn.backward") {
                            state.putBack(batch.entries.filter { $0.trashPath != nil })
                        }
                        .disabled(state.busy || batch.entries.allSatisfy { $0.trashPath == nil })
                    }
                }

                VStack(spacing: 0) {
                    ForEach(expanded ? batch.entries : Array(batch.entries.prefix(4))) { e in
                        HStack(spacing: 10) {
                            Image(nsImage: fileIcon(e.trashPath ?? e.originalPath))
                                .resizable()
                                .frame(width: 22, height: 22)
                            Text(e.name).font(uiFont(12)).lineLimit(1).help(e.originalPath)
                            Text(shortPath((e.originalPath as NSString).deletingLastPathComponent))
                                .font(mono(10.5))
                                .foregroundStyle(Theme.text3)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer()
                            Text(FS.format(e.size)).font(mono(11)).foregroundStyle(Theme.text2)
                            Button("Restore", systemImage: "arrow.uturn.backward") { state.putBack([e]) }
                                .buttonStyle(.reclaim(size: .small))
                                .help("Put back")
                                .disabled(e.trashPath == nil || state.busy)
                        }
                        .padding(.vertical, 5)
                    }
                    if batch.entries.count > 4 {
                        Button(expanded ? "Show less" : "+ \(batch.entries.count - 4) more") {
                            withAnimation(.snappy) { expanded.toggle() }
                        }
                        .buttonStyle(.reclaim(.plain))
                        .font(mono(10.5))
                        .foregroundStyle(Theme.text2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 4)
                    }
                }
                .card(padding: 12)
            }
            .padding(.bottom, 20)
        }
    }
}
