import SwiftUI
import ReclaimCore

struct BarSegment: Identifiable, Equatable {
    let id: String
    let bytes: Int64
}

/// Lightweight animation state hook preserved for views that notify the storage bar after removals.
@Observable
final class ParticleField {
    private(set) var active = false
    @ObservationIgnored private var stop: Task<Void, Never>?

    @MainActor func dissolve(_ id: String, fraction: Double) {
        active = true
        stop?.cancel()
        stop = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(600)) } catch { return }
            self?.active = false
        }
    }
}

/// Clean macOS-native segmented horizontal storage bar (System Settings style).
struct StorageBar: View {
    let segments: [BarSegment]
    let capacity: Int64
    var highlighted: String? = nil
    var scanning = false
    var cell: CGFloat = 4.5
    var gap: CGFloat = 1.5
    var field: ParticleField? = nil

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            let width = max(1, geo.size.width)
            let radius = min(7, geo.size.height * 0.4)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.primary.opacity(scheme == .dark ? 0.08 : 0.07))

                HStack(spacing: 1.5) {
                    ForEach(visibleSegments(width: width), id: \.id) { item in
                        let lit = highlighted == item.id
                        let dim = highlighted != nil && !lit
                        Rectangle()
                            .fill(Theme.color(item.id))
                            .opacity(dim ? 0.28 : 1)
                            .frame(width: item.width)
                            .animation(.easeOut(duration: 0.2), value: highlighted)
                    }
                    Spacer(minLength: 0)
                }
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                .animation(.snappy(duration: 0.35), value: segments)

                if scanning {
                    ScanningShimmer()
                        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1)
            )
        }
        .allowsHitTesting(false)
    }

    private func visibleSegments(width: CGFloat) -> [(id: String, width: CGFloat)] {
        guard capacity > 0 else { return [] }
        var total: Int64 = 0
        var out: [(String, CGFloat)] = []
        for seg in segments {
            let clamped = min(capacity - total, max(0, seg.bytes))
            guard clamped > 0 else { continue }
            total += clamped
            let w = max(2, CGFloat(clamped) / CGFloat(capacity) * width)
            out.append((seg.id, w))
        }
        return out
    }

    /// Quantize cumulative boundaries so hit testing and tests remain deterministic.
    func bands(columns: Int) -> [String: Range<Int>] {
        guard capacity > 0 else { return [:] }
        var result = [String: Range<Int>]()
        var total: Int64 = 0
        var start = 0
        for segment in segments {
            total += min(capacity - total, max(0, segment.bytes))
            let end = Int((Double(total) / Double(capacity) * Double(columns)).rounded())
            if end > start { result[segment.id] = start..<end }
            start = end
        }
        return result
    }

    private func columns(_ width: CGFloat) -> Int {
        max(1, Int((width / (cell + gap)).rounded()))
    }

    func category(at x: CGFloat, width: CGFloat) -> String? {
        guard x >= 0, x < width else { return nil }
        let count = columns(width)
        let index = Int(x / width * CGFloat(count))
        return bands(columns: count).first { $0.value.contains(index) }?.key
    }
}

private struct ScanningShimmer: View {
    @State private var phase: CGFloat = -0.5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            if !reduceMotion {
                LinearGradient(
                    colors: [.clear, .white.opacity(0.28), .clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: geo.size.width * 0.35)
                .offset(x: phase * geo.size.width)
                .onAppear {
                    withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                        phase = 1.2
                    }
                }
            }
        }
    }
}

typealias ParticleBar = StorageBar
