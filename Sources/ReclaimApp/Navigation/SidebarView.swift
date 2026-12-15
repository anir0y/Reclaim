import SwiftUI
import ReclaimCore

struct SidebarView: View {
    @Environment(AppState.self) var state
    @Binding var tool: Tool?
    @State private var hoverTool: Tool?
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Brand header (clears hidden-titlebar traffic lights)
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                        .fill(Theme.brandGradient)
                    ReclaimMark()
                        .fill(.white)
                        .padding(4.5)
                }
                .frame(width: 26, height: 26)
                .shadow(color: Theme.accent.opacity(0.25), radius: 5, y: 2)
                .accessibilityHidden(true)

                Text("Reclaim")
                    .font(uiFont(16.5, .bold))
                    .tracking(-0.3)

                Spacer()

                Text("v\(Updater.currentVersion)")
                    .font(mono(9.5, .medium))
                    .foregroundStyle(Theme.text3)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Theme.cardHi, in: Capsule())
            }
            .padding(.horizontal, 10)
            .padding(.top, 34)
            .padding(.bottom, 16)

            sectionHeader("CLEANUP")
            row(.cleanUp, badge: state.lastScan != nil && state.safeTotal > 0 ? FS.format(state.safeTotal) : nil)
            row(.smart, badge: nil)
            row(.apps, badge: nil)

            sectionHeader("INSPECT").padding(.top, 10)
            row(.large, badge: state.largeScanned ? String(state.largeFiles.count) : nil)
            row(.duplicates, badge: state.dupScanned ? String(state.dupGroups.count) : nil)
            row(.storage, badge: nil)

            sectionHeader("ARCHIVE").padding(.top, 10)
            row(.compress, badge: nil)
            row(.archives, badge: state.archives.records.isEmpty ? nil : String(state.archives.records.count))

            Rectangle().fill(Theme.line).frame(height: 1)
                .padding(.vertical, 10)
                .padding(.horizontal, 6)

            row(.history, badge: state.history.isEmpty ? nil : String(state.history.count))

            Spacer(minLength: 10)

            DiskSummary { tool = .storage }
                .padding(.bottom, 6)

            row(.settings, badge: nil)
            row(.author, badge: AuthorInfo.handle)
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 12)
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(uiFont(10, .semibold))
            .tracking(0.9)
            .foregroundStyle(Theme.text3)
            .padding(.horizontal, 10)
            .padding(.bottom, 4)
    }

    private func row(_ t: Tool, badge: String?) -> some View {
        let selected = (tool ?? .cleanUp) == t
        let hovered = !selected && hoverTool == t

        return HStack(spacing: 9) {
            Image(systemName: t.symbol)
                .font(.system(size: 13.5, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? Theme.accent : Theme.text2)
                .frame(width: 18)

            Text(t.rawValue)
                .font(uiFont(13, selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.primary : Color.primary.opacity(0.84))
                .lineLimit(1)

            Spacer(minLength: 4)

            if let badge {
                Text(badge)
                    .font(mono(10, .medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .foregroundStyle(selected ? Theme.accent : Theme.text2)
                    .background(
                        Capsule().fill(selected ? Theme.accent.opacity(0.14) : Color.primary.opacity(0.06))
                    )
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 31)
        .background {
            if selected {
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                        .fill(Theme.accent.opacity(scheme == .dark ? 0.16 : 0.11))
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(Theme.accent)
                        .frame(width: 3, height: 15)
                        .padding(.leading, 2)
                }
            } else if hovered {
                RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            }
        }
        .contentShape(Rectangle())
        .onHover { hoverTool = $0 ? t : (hoverTool == t ? nil : hoverTool) }
        .onTapGesture { tool = t }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { tool = t }
    }
}

struct DiskSummary: View {
    @Environment(AppState.self) var state
    let showMap: () -> Void
    @State private var hovered = false

    var body: some View {
        let fraction = Double(state.disk.used) / Double(max(1, state.disk.total))
        let tint: Color = fraction > 0.88 ? Theme.danger : fraction > 0.72 ? Theme.review : Theme.accent

        Button(action: showMap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "internaldrive")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(tint)
                    Text(state.disk.name)
                        .font(uiFont(12.5, .semibold))
                        .lineLimit(1)
                    Spacer()
                    Text("\(Int((fraction * 100).rounded()))%")
                        .font(mono(10.5, .semibold))
                        .foregroundStyle(tint)
                }

                LinearMeter(fraction: fraction, tint: tint, height: 6)

                HStack {
                    Text("\(FS.format(state.disk.free)) free")
                        .font(uiFont(11, .medium))
                        .foregroundStyle(Theme.text2)
                    Spacer()
                    Text("of \(FS.format(state.disk.total))")
                        .font(uiFont(10.5))
                        .foregroundStyle(Theme.text3)
                }
                .lineLimit(1)
            }
            .padding(11)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(hovered ? Theme.accent.opacity(0.45) : Theme.line, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .help("Open Storage Map")
    }
}
