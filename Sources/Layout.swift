import Cocoa

struct BarWindow {
    let rect: CGRect
    let visible: Bool
}

enum Layout {
    static func hidden(_ rect: CGRect, windows: [BarWindow], bars: [CGRect]) -> Bool {
        guard bars.contains(where: { $0.contains(CGPoint(x: rect.midX, y: rect.midY)) }) else { return true }
        let matching = windows.filter { abs($0.rect.midX - rect.midX) < 3 && abs($0.rect.midY - rect.midY) < 5 }
        return !matching.isEmpty && !matching.contains(where: { $0.visible })
    }

    static func panel(anchor: CGPoint, width: CGFloat, height: CGFloat, screen: CGRect) -> CGRect {
        let w = min(width, screen.width - 16)
        let x = max(screen.minX + 8, min(anchor.x - w / 2, screen.maxX - w - 8))
        return CGRect(x: x, y: anchor.y - height - 5, width: w, height: height).integral
    }
}
