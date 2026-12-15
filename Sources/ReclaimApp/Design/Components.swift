import SwiftUI
import ReclaimCore

// MARK: - Surface & Card Modifiers

struct CardStyle: ViewModifier {
    var padding: CGFloat = 18
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1)
            )
            .shadow(color: .black.opacity(scheme == .dark ? 0.22 : 0.045), radius: scheme == .dark ? 8 : 6, y: 2)
    }
}

extension View {
    func card(padding: CGFloat = 18) -> some View { modifier(CardStyle(padding: padding)) }

    /// Clean pill container for floating toasts.
    func glassCapsule() -> some View {
        background(
            Capsule(style: .continuous)
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.14), radius: 10, y: 4)
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Theme.line, lineWidth: 1)
        )
    }

    /// Clean pinned action bar at the bottom of a screen (never overlaps scroll content).
    func floatingSelection() -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(Theme.line).frame(height: 1)
            self
                .padding(.horizontal, 28)
                .padding(.vertical, 13)
                .frame(maxWidth: 1080)
                .frame(maxWidth: .infinity)
        }
        .background(.ultraThinMaterial)
    }
}

// MARK: - Badges & Section Labels

struct Tag: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text.uppercased())
            .font(mono(9.5, .semibold)).tracking(0.5)
            .padding(.horizontal, 6).padding(.vertical, 2.5)
            .foregroundStyle(color)
            .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}

struct SectionLabel: View {
    let title: String
    var value: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            Text(title.uppercased()).font(uiFont(11, .semibold)).tracking(0.8).foregroundStyle(Theme.text3)
            if let value { Text(value).font(mono(11, .medium)).foregroundStyle(Theme.text2) }
            Rectangle().fill(Theme.line).frame(height: 1)
        }
    }
}

// MARK: - Checkbox

struct Check: View {
    let on: Bool
    var mixed = false
    var color: Color = Theme.accent

    var body: some View {
        let active = on || mixed
        RoundedRectangle(cornerRadius: 4.5, style: .continuous)
            .fill(active ? color : Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .strokeBorder(active ? color : Color.primary.opacity(0.28), lineWidth: 1.25)
            )
            .overlay {
                if on {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.white)
                } else if mixed {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(.white)
                        .frame(width: 8, height: 2)
                }
            }
            .frame(width: 16, height: 16)
            .contentShape(Rectangle())
    }
}

// MARK: - Hold-to-Confirm Button

struct HoldFace: View {
    enum Phase: Equatable {
        case idle
        case pressing(Double)
        case working
        case completed(Double)
    }

    let title: String
    let permanent: Bool
    let duration: Double
    let width: CGFloat
    let phase: Phase
    var reducedMotion = false
    @Environment(\.colorScheme) private var scheme

    private var progress: Double {
        switch phase {
        case .idle: 0
        case .pressing(let elapsed): min(1, max(0, elapsed / duration))
        case .working, .completed: 1
        }
    }

    private var message: String {
        switch phase {
        case .idle:
            return title
        case .pressing(let elapsed):
            let seconds = max(0.1, (max(0, duration - elapsed) * 10).rounded(.up) / 10)
            return (permanent ? "Deleting in " : "Moving in ") + String(format: "%.1f s", seconds)
        case .working:
            return permanent ? "Deleting…" : "Moving…"
        case .completed:
            return permanent ? "Deleted" : "Moved to Trash"
        }
    }

    private var completed: Bool {
        if case .completed = phase { return true }
        return false
    }

    var body: some View {
        let height = ReclaimSize.large.height
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        let activeFill = completed ? Theme.safe : Theme.danger

        ZStack(alignment: .leading) {
            shape.fill(Theme.danger.opacity(scheme == .dark ? 0.16 : 0.10))

            if progress > 0 {
                Rectangle()
                    .fill(activeFill)
                    .frame(width: width * progress)
            }

            HStack(spacing: 7) {
                Image(systemName: completed ? "checkmark.circle.fill" : (permanent ? "trash.slash.fill" : "trash"))
                    .font(.system(size: 13, weight: .semibold))
                Text(message)
                    .font(ReclaimSize.large.font)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.88)
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(progress > 0.45 ? Color.white : Theme.danger)
        }
        .frame(width: width, height: height)
        .clipShape(shape)
        .overlay(
            shape.strokeBorder(
                (completed ? Theme.safe : Theme.danger).opacity(progress > 0 ? 0.8 : 0.35),
                lineWidth: 1
            )
        )
        .scaleEffect(!reducedMotion && progress > 0 && !completed ? 0.985 : 1)
        .animation(.easeOut(duration: 0.14), value: phase == .idle || completed)
    }
}

struct HoldButton: View {
    let title: String
    var permanent = false
    var duration: Double = 1.5
    var width: CGFloat = 280
    var disabled = false
    var completed: Date? = nil
    let action: () -> Void

    @State private var started: Date?
    @State private var submitted = false
    @Environment(\.accessibilityReduceMotion) private var reducedMotion

    private var blocked: Bool { disabled || completed != nil }

    private func phase(_ now: Date) -> HoldFace.Phase {
        if let completed { return .completed(now.timeIntervalSince(completed)) }
        if submitted && disabled { return .working }
        if let started { return .pressing(now.timeIntervalSince(started)) }
        return .idle
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: started == nil && completed == nil)) { tick in
            HoldFace(
                title: title, permanent: permanent, duration: duration, width: width,
                phase: phase(tick.date), reducedMotion: reducedMotion
            )
        }
        .opacity(disabled && !submitted && completed == nil ? ButtonTokens.disabledOpacity : 1)
        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .onLongPressGesture(
            minimumDuration: duration, maximumDistance: 40,
            pressing: { pressing in
                started = pressing && !blocked ? Date() : nil
            },
            perform: {
                guard !blocked else { return }
                started = nil
                submitted = true
                action()
            }
        )
        .onChange(of: blocked) { _, value in
            started = nil
            if !value { submitted = false }
        }
        .onChange(of: completed) { _, _ in submitted = false }
        .accessibilityElement()
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { if !blocked { action() } }
        .disabled(blocked)
        .help("Hold to confirm. Release early to cancel.")
    }
}

// MARK: - Animated Byte Counter

struct Counter: View {
    let bytes: Int64
    var size: CGFloat = 30
    var fullSizeUnit = false
    var body: some View {
        let parts = FS.format(bytes).split(separator: " ")
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(String(parts.first ?? "0"))
                .font(uiFont(size, .semibold))
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(bytes)))
            Text(parts.dropFirst().joined(separator: " "))
                .font(fullSizeUnit ? uiFont(size, .medium) : uiFont(size * 0.56, .medium))
                .foregroundStyle(fullSizeUnit ? Color.primary : Theme.text2)
        }
        .animation(.snappy(duration: 0.45), value: bytes)
    }
}

// MARK: - Compact Linear & Ring Progress Meters

struct LinearMeter: View {
    let fraction: Double
    var tint: Color = Theme.accent
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            let clamped = min(1, max(0, fraction))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.09))
                Capsule()
                    .fill(tint)
                    .frame(width: max(clamped > 0 ? height : 0, geo.size.width * clamped))
            }
        }
        .frame(height: height)
    }
}

struct StorageRing: View {
    let fraction: Double
    let tint: Color
    var size: CGFloat = 74
    var lineWidth: CGFloat = 8

    var body: some View {
        let clamped = min(1, max(0, fraction))
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: clamped)
                .stroke(
                    LinearGradient(colors: [tint, tint.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.snappy(duration: 0.6), value: clamped)
            VStack(spacing: 1) {
                Text("\(Int((clamped * 100).rounded()))%")
                    .font(uiFont(size * 0.24, .bold))
                    .monospacedDigit()
                Text("used")
                    .font(uiFont(size * 0.13, .medium))
                    .foregroundStyle(Theme.text3)
            }
        }
        .frame(width: size, height: size)
    }
}
