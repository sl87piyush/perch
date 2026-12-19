import SwiftUI

struct GlassSector: Shape {
    let index: Int
    let count: Int
    let innerRadius: CGFloat

    var angle: CGFloat { CGFloat(index) * 2 * .pi / CGFloat(count) - .pi / 2 }

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        var path = Path()
        if count == 1 {
            path.addEllipse(in: rect)
            path.addEllipse(in: rect.insetBy(dx: outer - innerRadius, dy: outer - innerRadius),
                            transform: CGAffineTransform(translationX: 0, y: 2 * rect.midY).scaledBy(x: 1, y: -1))
            return path
        }
        let half = CGFloat.pi / CGFloat(count)
        let start = Angle.radians(angle - half)
        let end = Angle.radians(angle + half)
        path.addArc(center: center, radius: outer, startAngle: start, endAngle: end, clockwise: false)
        path.addArc(center: center, radius: innerRadius, startAngle: end, endAngle: start, clockwise: true)
        path.closeSubpath()
        return path
    }
}

struct FrostedDisc: NSViewRepresentable {
    let diameter: CGFloat

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.material = .hudWindow
        view.appearance = NSAppearance(named: .darkAqua)
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        let size = NSSize(width: diameter, height: diameter)
        guard view.maskImage?.size != size else { return }
        view.maskImage = NSImage(size: size, flipped: false) { rect in
            NSColor.white.setFill()
            NSBezierPath(ovalIn: rect).fill()
            return true
        }
    }
}
