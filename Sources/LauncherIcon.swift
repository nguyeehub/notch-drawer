import AppKit

enum LauncherIcon {
    // Draw once per backing scale. AppKit supplies the menu bar tint.
    static let image: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            let body = NSBezierPath(roundedRect: NSRect(x: 0.8, y: 1.8, width: 16.4, height: 14.4),
                                    xRadius: 3.6, yRadius: 3.6)
            body.lineWidth = 1.6
            body.stroke()
            NSBezierPath(roundedRect: NSRect(x: 5.5, y: 13.5, width: 7, height: 3.5),
                         xRadius: 1.35, yRadius: 1.35).fill()

            let lip = NSBezierPath()
            lip.move(to: NSPoint(x: 0.8, y: 7.5))
            lip.curve(to: NSPoint(x: 4, y: 10.5), controlPoint1: NSPoint(x: 0.8, y: 9.5), controlPoint2: NSPoint(x: 2, y: 10.5))
            lip.line(to: NSPoint(x: 14, y: 10.5))
            lip.curve(to: NSPoint(x: 17.2, y: 7.5), controlPoint1: NSPoint(x: 16, y: 10.5), controlPoint2: NSPoint(x: 17.2, y: 9.5))
            lip.lineWidth = 1.5
            lip.stroke()

            for x in [4.0, 12.0] {
                NSBezierPath(ovalIn: NSRect(x: x, y: 6, width: 2, height: 2.6)).fill()
            }
            let smile = NSBezierPath()
            smile.move(to: NSPoint(x: 7.2, y: 5.9))
            smile.curve(to: NSPoint(x: 10.8, y: 5.9),
                        controlPoint1: NSPoint(x: 8, y: 4.45),
                        controlPoint2: NSPoint(x: 10, y: 4.45))
            smile.lineWidth = 1.4
            smile.lineCapStyle = .round
            smile.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Notch Drawer"
        return image
    }()
}
