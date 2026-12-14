import SwiftUI

/// Minimal geometric mark for Reclaim: a clean recovery arc with an inner core dot.
struct ReclaimMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let d = min(rect.width, rect.height)
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerR = d * 0.44
        let innerR = d * 0.27
        let startAngle = Angle.degrees(-55)
        let endAngle = Angle.degrees(225)

        // Sweeping circular arc (thick ring segment)
        var arc = Path()
        arc.addArc(center: center, radius: outerR, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        arc.addArc(center: center, radius: innerR, startAngle: endAngle, endAngle: startAngle, clockwise: true)
        arc.closeSubpath()
        path.addPath(arc)

        // Crisp triangular arrowhead at the leading tip (-55°)
        let tipAngle = CGFloat(startAngle.radians)
        let midR = (outerR + innerR) * 0.5
        let arrowTip = CGPoint(
            x: center.x + cos(tipAngle - 0.34) * (midR * 1.04),
            y: center.y + sin(tipAngle - 0.34) * (midR * 1.04)
        )
        let arrowOuter = CGPoint(
            x: center.x + cos(tipAngle + 0.08) * (outerR + d * 0.08),
            y: center.y + sin(tipAngle + 0.08) * (outerR + d * 0.08)
        )
        let arrowInner = CGPoint(
            x: center.x + cos(tipAngle + 0.08) * (innerR - d * 0.06),
            y: center.y + sin(tipAngle + 0.08) * (innerR - d * 0.06)
        )
        var head = Path()
        head.move(to: arrowTip)
        head.addLine(to: arrowOuter)
        head.addLine(to: arrowInner)
        head.closeSubpath()
        path.addPath(head)

        // Centered disk core dot
        let coreR = d * 0.105
        path.addEllipse(in: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2))

        return path
    }
}
