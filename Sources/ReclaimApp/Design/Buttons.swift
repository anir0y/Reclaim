import SwiftUI

// MARK: - Button Design System

enum ReclaimRole: Equatable {
    case primary
    case secondary
    case destructive
    case icon
    case plain
}

enum ReclaimSize {
    case small, regular, large

    var height: CGFloat { switch self { case .small: 24; case .regular: 30; case .large: 38 } }
    var font: Font { switch self { case .small: uiFont(11.5, .medium); case .regular: uiFont(12.5, .medium); case .large: uiFont(13.5, .semibold) } }
    var iconSize: CGFloat { switch self { case .small: 10.5; case .regular: 12; case .large: 14 } }
    var padding: CGFloat { switch self { case .small: 10; case .regular: 13; case .large: 18 } }
}

enum ButtonTokens {
    static let primaryTint = Theme.accent
    static let primaryText = Color.white
    static let destructiveTint = Theme.danger
    static let neutralText = Color.primary
    static let solid = Color(nsColor: .controlBackgroundColor)
    static let stroke = Theme.line
    static let disabledOpacity = 0.42
    static let hoverLift = 0.06
    static let pressedScale = 0.98
    static let spacing: CGFloat = 5
}

struct ButtonSurface: View {
    var role: ReclaimRole
    var selected = false
    var hovered = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        ZStack {
            if role == .plain {
                Color.clear
            } else {
                shape.fill(fillColor)
                if hovered {
                    shape.fill(Color.primary.opacity(role == .primary ? 0.10 : ButtonTokens.hoverLift))
                }
                if role != .primary {
                    shape.strokeBorder(
                        strokeColor,
                        lineWidth: contrast == .increased ? 1.5 : 1
                    )
                }
            }
        }
    }

    private var fillColor: Color {
        switch role {
        case .primary:
            return ButtonTokens.primaryTint
        case .destructive:
            return ButtonTokens.destructiveTint.opacity(scheme == .dark ? 0.20 : 0.12)
        case .plain:
            return .clear
        default:
            if selected { return Theme.accent.opacity(scheme == .dark ? 0.22 : 0.14) }
            return ButtonTokens.solid
        }
    }

    private var strokeColor: Color {
        switch role {
        case .destructive:
            return ButtonTokens.destructiveTint.opacity(0.35)
        default:
            if selected { return Theme.accent.opacity(0.45) }
            return contrast == .increased ? Color.primary.opacity(0.35) : ButtonTokens.stroke
        }
    }
}

struct ReclaimButtonStyle: ButtonStyle {
    var role: ReclaimRole = .secondary
    var size: ReclaimSize = .regular
    var loading = false
    var selected = false
    var fill = false

    func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration, style: self)
    }

    private struct Face: View {
        let configuration: Configuration
        let style: ReclaimButtonStyle
        @State private var hovered = false
        @Environment(\.isEnabled) private var enabled
        @Environment(\.isFocused) private var focused
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let size = style.size
            let isIcon = style.role == .icon
            HStack(spacing: ButtonTokens.spacing) {
                if style.loading {
                    ProgressView().controlSize(.small).scaleEffect(size == .small ? 0.7 : 0.8)
                        .frame(width: size.iconSize + 4, height: size.iconSize + 4)
                }
                if !(isIcon && style.loading) {
                    configuration.label
                        .labelStyle(ReclaimLabelStyle(iconOnly: isIcon, iconSize: size.iconSize))
                }
            }
            .font(size.font)
            .lineLimit(1)
            .foregroundStyle(foreground)
            .padding(.horizontal, style.role == .plain ? 0 : isIcon ? 0 : size.padding)
            .frame(minWidth: isIcon ? size.height : nil, maxWidth: style.fill ? .infinity : nil)
            .frame(height: style.role == .plain ? nil : size.height)
            .background { ButtonSurface(role: style.role, selected: style.selected, hovered: hovered && enabled) }
            .overlay {
                if focused && style.role != .plain {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Theme.accent.opacity(0.9), lineWidth: 2)
                        .padding(-2)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .opacity(enabled ? (configuration.isPressed ? 0.82 : 1) : ButtonTokens.disabledOpacity)
            .scaleEffect(configuration.isPressed && !reduceMotion && style.role != .plain ? ButtonTokens.pressedScale : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
            .onHover { hovered = $0 }
            .allowsHitTesting(!style.loading)
            .accessibilityAddTraits(style.selected ? .isSelected : [])
        }

        private var foreground: AnyShapeStyle {
            switch style.role {
            case .primary: AnyShapeStyle(ButtonTokens.primaryText)
            case .destructive: AnyShapeStyle(Theme.danger)
            case .plain: AnyShapeStyle(HierarchicalShapeStyle.primary.opacity(hovered && enabled ? 0.72 : 1))
            default: AnyShapeStyle(style.selected ? Theme.accent : ButtonTokens.neutralText)
            }
        }
    }
}

struct ReclaimLabelStyle: LabelStyle {
    var iconOnly = false
    var iconSize: CGFloat = 12
    func makeBody(configuration: Configuration) -> some View {
        if iconOnly {
            configuration.icon.font(.system(size: iconSize, weight: .medium))
        } else {
            HStack(spacing: ButtonTokens.spacing) {
                configuration.icon.font(.system(size: iconSize, weight: .medium))
                configuration.title
            }
        }
    }
}

extension ButtonStyle where Self == ReclaimButtonStyle {
    static func reclaim(_ role: ReclaimRole = .secondary, size: ReclaimSize = .regular,
                        loading: Bool = false, selected: Bool = false, fill: Bool = false) -> ReclaimButtonStyle {
        ReclaimButtonStyle(role: role, size: size, loading: loading, selected: selected, fill: fill)
    }
}

extension View {
    func reclaimControls() -> some View { buttonStyle(.reclaim()) }
}
