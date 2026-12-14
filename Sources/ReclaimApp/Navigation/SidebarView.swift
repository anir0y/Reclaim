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
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Theme.accent)
                    ReclaimMark()
                        .fill(.white)
                        .padding(4.5)
                }
                .frame(width: 24, height: 24)
                .accessibilityHidden(true)

                Text("Reclaim")
                    .font(uiFont(16, .semibold))
                    .tracking(-0.3)
            }
            .padding(.horizontal, 12)
            .padding(.top, 34)
            .padding(.bottom, 18)

            sectionHeader("CLEANUP")
            row(.cleanUp, badge: nil)
            row(.smart, badge: nil)
            row(.apps, badge: nil)

            sectionHeader("INSPECT").padding(.top, 10)
            row(.large, badge: state.largeScanned ? String(state.largeFiles.count) : nil)
            row(.duplicates, badge: state.dupScanned ? String(state.dupGroups.count) : nil)
            row(.storage, badge: nil)

            sectionHeader("ARCHIVE").padding(.top, 10)
            row(.compress, badge: nil)
            row(.archives, badge: state.archives.records.isEmpty ? nil : String(state.archives.records.count))

            Divider().padding(.vertical, 10).padding(.horizontal, 6)

            row(.history, badge: nil)

            Spacer(minLength: 12)

            DiskSummary { tool = .storage }
                .padding(.bottom, 6)

            row(.settings, badge: nil)
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 12)
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(uiFont(10, .semibold))
            .tracking(0.8)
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
                .foregroundStyle(selected ? Color.primary : Color.primary.opacity(0.85))
                .lineLimit(1)

            Spacer(minLength: 4)

            if let badge {
                Text(badge)
                    .font(mono(10.5, .medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .foregroundStyle(selected ? Theme.accent : Theme.text2)
                    .background(
                        Capsule().fill(selected ? Theme.accent.opacity(0.14) : Color.primary.opacity(0.07))
                    )
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 32)
        .background {
            if selected {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Theme.accent.opacity(scheme == .dark ? 0.16 : 0.12))
            } else if hovered {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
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

    var body: some View {
        let fraction = Double(state.disk.used) / Double(max(1, state.disk.total))
        let tint: Color = fraction > 0.88 ? Theme.danger : fraction > 0.72 ? Theme.review : Theme.accent

        Button(action: showMap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "internaldrive")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.text2)
                    Text(state.disk.name)
                        .font(uiFont(12.5, .medium))
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.text3)
                }

                LinearMeter(fraction: fraction, tint: tint, height: 6)

                Text("\(FS.format(state.disk.free)) free of \(FS.format(state.disk.total))")
                    .font(uiFont(11))
                    .foregroundStyle(Theme.text2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .padding(11)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .help("Open Storage Map")
    }
}
