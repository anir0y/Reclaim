import SwiftUI

@main
struct MakeIcon {
    @MainActor static func main() throws {
        _ = NSApplication.shared
        for size in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let d = CGFloat(size)
                let icon = RoundedRectangle(cornerRadius: d * 0.22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.08, green: 0.68, blue: 0.62),
                                Color(red: 0.04, green: 0.44, blue: 0.48),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: d * 0.22, style: .continuous)
                            .strokeBorder(.white.opacity(0.22), lineWidth: max(0.5, d * 0.012))
                    )
                    .overlay {
                        ReclaimMark()
                            .fill(.white)
                            .padding(d * 0.19)
                            .shadow(color: .black.opacity(0.18), radius: d * 0.02, y: d * 0.015)
                    }
                    .frame(width: d * 0.82, height: d * 0.82)
                    .shadow(color: .black.opacity(0.25), radius: d * 0.03, y: d * 0.02)
                    .frame(width: d, height: d)

                let renderer = ImageRenderer(content: icon)
                renderer.scale = CGFloat(scale)
                let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
                let bitmap = NSBitmapImageRep(cgImage: renderer.cgImage!)
                try bitmap.representation(using: .png, properties: [:])!.write(
                    to: URL(fileURLWithPath: ".build/Reclaim.iconset/" + name)
                )
            }
        }
    }
}
