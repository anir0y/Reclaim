import SwiftUI
import ReclaimCore

struct MenuPanel: View {
    @Environment(AppState.self) var state
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Theme.accent)
                    ReclaimMark().fill(.white).padding(3.5)
                }
                .frame(width: 22, height: 22)

                Text("Reclaim").font(uiFont(15, .semibold))
                Spacer()
                Text(state.disk.name).font(uiFont(11.5)).foregroundStyle(Theme.text2).lineLimit(1)
            }

            // Disk summary
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Counter(bytes: state.disk.free, size: 24)
                    Text("free of \(FS.format(state.disk.total))")
                        .font(uiFont(11.5))
                        .foregroundStyle(Theme.text2)
                    Spacer()
                    let usedPct = Double(state.disk.used) / Double(max(1, state.disk.total))
                    Text(usedPct.formatted(.percent.precision(.fractionLength(0))))
                        .font(mono(11.5, .semibold))
                        .foregroundStyle(usedPct > 0.85 ? Theme.danger : Theme.accent)
                }

                StorageBar(segments: state.segments, capacity: state.disk.total, scanning: state.measuring)
                    .frame(height: 12)
            }

            // Metrics
            VStack(spacing: 6) {
                statRow("Used", FS.format(state.disk.used))
                statRow(
                    "Ready to free",
                    state.scanning ? "Scanning…" : state.lastScan == nil ? "—" : FS.format(state.safeTotal),
                    color: Theme.accent
                )
                Divider().padding(.vertical, 2)
                statRow("Memory", "\(FS.format(Int64(state.memory.used))) / \(FS.format(Int64(state.memory.total)))")
                statRow("CPU", state.cpu.formatted(.percent.precision(.fractionLength(0))))
            }

            // Actions
            HStack(spacing: 8) {
                Button {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                } label: {
                    HStack {
                        Text("Open Reclaim")
                        Spacer()
                        Text("⌥⌘R").font(mono(10)).opacity(0.75)
                    }
                }
                .buttonStyle(.reclaim(.primary, fill: true))
                .keyboardShortcut("r", modifiers: [.command, .option])

                Button("Smart Cleanup", systemImage: "wand.and.stars") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                    state.route = .smart([])
                }
                .buttonStyle(.reclaim(.icon))
                .help("Smart Cleanup")

                Button("Quit", systemImage: "power") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.reclaim(.icon))
                .help("Quit Reclaim")
            }
        }
        .padding(16)
        .frame(width: 310)
        .background(Theme.bg)
        .reclaimControls()
        .onAppear {
            state.refreshStats()
            if state.slices.isEmpty && !state.measuring { state.measureBreakdown() }
            if state.lastScan == nil && !state.scanning { state.scan() }
        }
    }

    private func statRow(_ label: String, _ value: String, color: Color = .primary) -> some View {
        HStack {
            Text(label).font(uiFont(12)).foregroundStyle(Theme.text2)
            Spacer(minLength: 8)
            Text(value).font(mono(11.5, .medium)).foregroundStyle(color).lineLimit(1)
        }
    }
}
