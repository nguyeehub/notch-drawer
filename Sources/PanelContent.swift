import Cocoa
import SwiftUI

/// Give the glass and the controls the same frame. The glass is decorative
/// and must never size, inset or clip the SwiftUI content independently.
final class PanelContent: NSView {
    let host: NSHostingView<Drawer>
    let backdrop: NSView

    init(model: Model) {
        host = NSHostingView(rootView: Drawer(model: model))
        host.sizingOptions = []
        let radius: CGFloat = 21
        if let glass = NSClassFromString("NSGlassEffectView") as? NSView.Type {
            backdrop = glass.init(frame: .zero)
            if backdrop.responds(to: NSSelectorFromString("setCornerRadius:")) {
                backdrop.setValue(radius, forKey: "cornerRadius")
            }
        } else {
            let material = NSVisualEffectView()
            material.material = .popover
            material.state = .active
            backdrop = material
        }
        super.init(frame: NSRect(origin: .zero, size: model.layout.size))
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.cornerRadius = radius
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
        autoresizesSubviews = false
        addSubview(backdrop)
        addSubview(host)
        fitLayers()
    }

    required init?(coder: NSCoder) { fatalError("Use init(model:)") }

    override func layout() {
        super.layout()
        fitLayers()
    }

    func fitLayers() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if backdrop.frame != bounds { backdrop.frame = bounds }
        if host.frame != bounds { host.frame = bounds }
        CATransaction.commit()
    }
}
