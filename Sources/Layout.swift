import Cocoa

struct BarWindow {
    let rect: CGRect
    let visible: Bool
}

enum Layout {
    // The first screen owns the primary menu bar. A secondary laptop
    // display can still accept notch clicks independently.
    static func needsLauncher(notches: [CGRect], forceIcon: Bool) -> Bool {
        forceIcon || notches.first?.isEmpty == true
    }

    static func launcherPosition(saved: Double, divider: Double) -> Double {
        // Status item positions count from the right edge.
        saved < divider ? saved : max(0, divider - 32)
    }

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

extension Layout {
    // Reserve enough space to put the divider itself into notch overflow.
    // Shorter spacers can force macOS to reorder the visible controls.
    static func anchorWidth(rightArea: CGFloat) -> CGFloat {
        max(1, rightArea - 164)
    }

    static func centeredOrigin(_ rect:CGRect, screen:CGRect, barHeight:CGFloat) -> CGPoint? {
        guard rect.minY >= screen.minY - 8, rect.minY <= screen.minY + barHeight + 24,
              rect.height > 35, rect.width > 35, rect.width < screen.width - 16,
              rect.height < screen.height - barHeight - 8 else { return nil }
        return CGPoint(x:(screen.midX - rect.width/2).rounded(), y:screen.minY + barHeight + 3)
    }
}

struct DrawerSize {
    let primary: Int
    let hidden: Int
    let expanded: Bool
    let setup: Bool
    let trusted: Bool
    let message: Bool

    var columns: Int { min(10, max(7, primary)) }
    func rows(_ count:Int) -> Int { max(1, (count + columns - 1) / columns) }
    func grid(_ count:Int) -> CGFloat { CGFloat(min(4,rows(count)) * 38) }
    var size: CGSize {
        var height:CGFloat = 20 + 26
        if trusted {
            height += grid(primary) + 11
            if expanded { height += grid(hidden) + 5 }
            if setup { height += 57 }
        } else { height += 85 }
        if message { height += 49 }
        return CGSize(width:columns * 44 + 24, height:Int(height))
    }
}
