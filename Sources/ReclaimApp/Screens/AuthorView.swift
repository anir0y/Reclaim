import SwiftUI
import ReclaimCore

enum AuthorInfo {
    static let name = "Animesh Roy"
    static let handle = "@anir0y"
    static let initials = "AR"
    static let role = "Creator of Reclaim"
    static let bio = "Built for a calmer, faster Mac — clear caches, inspect disk usage, and review files with local AI CLIs without risking what matters."
    static let githubURL = URL(string: "https://github.com/anir0y")!
    static let xURL = URL(string: "https://x.com/anir0y")!
}

// MARK: - Crisp Vector Brand Icons

struct GitHubIcon: Shape {
    func path(in rect: CGRect) -> Path {
        // Clean Octocat silhouette normalized to 24x24
        let sx = rect.width / 24
        let sy = rect.height / 24
        var p = Path()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        p.move(to: pt(12, 1.5))
        p.addCurve(to: pt(1.5, 12.1), control1: pt(6.1, 1.5), control2: pt(1.5, 6.2))
        p.addCurve(to: pt(8.7, 22.1), control1: pt(1.5, 16.8), control2: pt(4.5, 20.7))
        p.addCurve(to: pt(9.4, 21.5), control1: pt(9.2, 22.2), control2: pt(9.4, 21.9))
        p.addLine(to: pt(9.4, 19.4))
        p.addCurve(to: pt(5.3, 18.0), control1: pt(6.5, 20.0), control2: pt(5.9, 18.2))
        p.addCurve(to: pt(4.0, 16.6), control1: pt(4.8, 17.0), control2: pt(4.2, 16.7))
        p.addCurve(to: pt(5.2, 16.6), control1: pt(3.2, 16.1), control2: pt(4.1, 16.1))
        p.addCurve(to: pt(6.9, 18.2), control1: pt(6.1, 16.7), control2: pt(6.5, 17.5))
        p.addCurve(to: pt(9.5, 18.8), control1: pt(7.8, 19.7), control2: pt(9.1, 19.2))
        p.addCurve(to: pt(10.2, 17.4), control1: pt(9.6, 18.2), control2: pt(9.9, 17.7))
        p.addCurve(to: pt(5.4, 12.1), control1: pt(7.8, 17.1), control2: pt(5.4, 16.2))
        p.addCurve(to: pt(6.5, 9.2), control1: pt(5.4, 10.9), control2: pt(5.8, 9.9))
        p.addCurve(to: pt(6.6, 6.3), control1: pt(6.4, 8.9), control2: pt(6.0, 7.8))
        p.addCurve(to: pt(9.5, 7.5), control1: pt(6.6, 6.3), control2: pt(7.5, 6.0))
        p.addCurve(to: pt(14.5, 7.5), control1: pt(10.4, 7.2), control2: pt(13.6, 7.2))
        p.addCurve(to: pt(17.4, 6.3), control1: pt(16.5, 6.0), control2: pt(17.4, 6.3))
        p.addCurve(to: pt(17.5, 9.2), control1: pt(18.0, 7.8), control2: pt(17.6, 8.9))
        p.addCurve(to: pt(18.6, 12.1), control1: pt(18.2, 9.9), control2: pt(18.6, 10.9))
        p.addCurve(to: pt(13.8, 17.4), control1: pt(18.6, 16.2), control2: pt(16.2, 17.1))
        p.addCurve(to: pt(14.6, 19.5), control1: pt(14.3, 17.8), control2: pt(14.6, 18.6))
        p.addLine(to: pt(14.6, 21.5))
        p.addCurve(to: pt(15.3, 22.1), control1: pt(14.6, 21.9), control2: pt(14.8, 22.2))
        p.addCurve(to: pt(22.5, 12.1), control1: pt(19.5, 20.7), control2: pt(22.5, 16.8))
        p.addCurve(to: pt(12, 1.5), control1: pt(22.5, 6.2), control2: pt(17.9, 1.5))
        p.closeSubpath()
        return p
    }
}

struct XBrandIcon: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 24
        let sy = rect.height / 24
        var p = Path()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        p.move(to: pt(18.24, 2.25))
        p.addLine(to: pt(21.55, 2.25))
        p.addLine(to: pt(14.33, 10.51))
        p.addLine(to: pt(22.83, 21.75))
        p.addLine(to: pt(16.17, 21.75))
        p.addLine(to: pt(10.96, 14.93))
        p.addLine(to: pt(4.99, 21.75))
        p.addLine(to: pt(1.68, 21.75))
        p.addLine(to: pt(9.41, 12.91))
        p.addLine(to: pt(1.25, 2.25))
        p.addLine(to: pt(8.08, 2.25))
        p.addLine(to: pt(12.79, 8.48))
        p.closeSubpath()

        p.move(to: pt(17.08, 19.77))
        p.addLine(to: pt(18.92, 19.77))
        p.addLine(to: pt(7.08, 4.13))
        p.addLine(to: pt(5.12, 4.13))
        p.closeSubpath()
        return p
    }
}

// MARK: - Dedicated Author Screen

struct AuthorView: View {
    @State private var copied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Hero profile card
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 16) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Theme.brandGradient)
                            Text(AuthorInfo.initials)
                                .font(uiFont(24, .bold))
                                .foregroundStyle(.white)
                                .tracking(-0.5)
                        }
                        .frame(width: 64, height: 64)
                        .shadow(color: Theme.accent.opacity(0.28), radius: 10, y: 4)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text(AuthorInfo.name)
                                    .font(uiFont(20, .bold))
                                    .tracking(-0.3)
                                Tag(text: AuthorInfo.handle, color: Theme.accent)
                            }
                            Text(AuthorInfo.role)
                                .font(uiFont(13, .medium))
                                .foregroundStyle(Theme.text2)
                        }
                        Spacer()

                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(AuthorInfo.handle, forType: .string)
                            withAnimation(.snappy) { copied = true }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                                withAnimation(.snappy) { copied = false }
                            }
                        } label: {
                            Label(copied ? "Copied" : "Copy handle", systemImage: copied ? "checkmark" : "doc.on.doc")
                        }
                    }

                    Text(AuthorInfo.bio)
                        .font(uiFont(13))
                        .foregroundStyle(Theme.text2)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)

                    // Social link cards
                    HStack(spacing: 12) {
                        SocialLinkTile(
                            title: "GitHub",
                            subtitle: "github.com/anir0y",
                            url: AuthorInfo.githubURL,
                            tint: Color.primary
                        ) {
                            GitHubIcon().fill(.primary).frame(width: 18, height: 18)
                        }

                        SocialLinkTile(
                            title: "X (Twitter)",
                            subtitle: "x.com/anir0y",
                            url: AuthorInfo.xURL,
                            tint: Theme.accent
                        ) {
                            XBrandIcon().fill(.primary, style: FillStyle(eoFill: true)).frame(width: 16, height: 16)
                        }
                    }
                }
                .card(padding: 22)

                // Core principles
                HStack(spacing: 12) {
                    principleTile(
                        symbol: "trash.slash",
                        tint: Theme.safe,
                        title: "Trash-First Safety",
                        detail: "Every removal moves to Trash and can be restored in one click."
                    )
                    principleTile(
                        symbol: "terminal",
                        tint: Theme.accent,
                        title: "Local-First AI",
                        detail: "Works directly with Claude, Agy, and Codex CLIs on your Mac."
                    )
                    principleTile(
                        symbol: "bolt.shield",
                        tint: Color.adaptive(light: 0x2563EB, dark: 0x60A5FA),
                        title: "Native & Accurate",
                        detail: "Pure SwiftUI with real APFS footprint accounting and fast scans."
                    )
                }

                // App metadata card
                VStack(alignment: .leading, spacing: 12) {
                    Text("About Reclaim").font(uiFont(14, .semibold))
                    Divider()
                    metaRow("Application", "Reclaim")
                    metaRow("Version", Updater.currentVersion)
                    metaRow("Author", "\(AuthorInfo.name) (\(AuthorInfo.handle))")
                    metaRow("License", "GNU General Public License v3.0")
                    metaRow("Platform", "macOS 14+ · Native SwiftUI")
                }
                .card(padding: 18)
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 28)
            .frame(maxWidth: 920)
            .frame(maxWidth: .infinity)
        }
    }

    private func principleTile(symbol: String, tint: Color, title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            Text(title).font(uiFont(13, .semibold))
            Text(detail)
                .font(uiFont(11.5))
                .foregroundStyle(Theme.text2)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 16)
    }

    private func metaRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(uiFont(12.5)).foregroundStyle(Theme.text2)
            Spacer()
            Text(value).font(mono(12, .medium))
        }
    }
}

private struct SocialLinkTile<Icon: View>: View {
    let title: String
    let subtitle: String
    let url: URL
    let tint: Color
    @ViewBuilder var icon: Icon
    @State private var hovered = false

    var body: some View {
        Button {
            NSWorkspace.shared.open(url)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Theme.cardHi)
                    icon
                }
                .frame(width: 38, height: 38)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(uiFont(13.5, .semibold))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(mono(11.5))
                        .foregroundStyle(Theme.text2)
                }

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(hovered ? Theme.accent : Theme.text3)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(hovered ? Theme.accent.opacity(0.08) : Theme.cardHi)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(hovered ? Theme.accent.opacity(0.45) : Theme.line, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .help("Open \(url.absoluteString)")
    }
}

// MARK: - Compact Author Card (for Settings)

struct AuthorSummaryCard: View {
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Theme.brandGradient)
                Text(AuthorInfo.initials)
                    .font(uiFont(14, .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(AuthorInfo.name).font(uiFont(13.5, .semibold))
                    Text(AuthorInfo.handle).font(mono(11)).foregroundStyle(Theme.text2)
                }
                Text("Creator of Reclaim").font(uiFont(11.5)).foregroundStyle(Theme.text2)
            }

            Spacer()

            Button {
                NSWorkspace.shared.open(AuthorInfo.githubURL)
            } label: {
                HStack(spacing: 5) {
                    GitHubIcon().fill(.primary).frame(width: 12, height: 12)
                    Text("GitHub")
                }
            }

            Button {
                NSWorkspace.shared.open(AuthorInfo.xURL)
            } label: {
                HStack(spacing: 5) {
                    XBrandIcon().fill(.primary, style: FillStyle(eoFill: true)).frame(width: 11, height: 11)
                    Text("X")
                }
            }
        }
        .card()
    }
}
