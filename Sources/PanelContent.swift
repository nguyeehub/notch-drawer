import Cocoa
import SwiftUI

/// Keep the expanded stack at the top while the glass reveals its lower rows.
final class PanelContent: NSView {
    private let model: Model
    private var link: CADisplayLink?
    private var startTime = 0.0
    private var startHeight: CGFloat = 0
    private var destination = NSRect.zero
    private var expanded = false
    override var isFlipped: Bool { true }
    let host: NSHostingView<Drawer>
    let backdrop: NSView

    init(model: Model) {
        self.model = model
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
        var canvas = bounds
        canvas.size.height = max(bounds.height, model.layout.size.height,
                                 model.closing ? startHeight : 0)
        if host.frame != canvas { host.frame = canvas }
        CATransaction.commit()
    }

    func resize(to target: NSRect, animated: Bool) {
        guard let window else { return }
        let toggled = expanded != model.expanded
        expanded = model.expanded
        if animated, link != nil, destination == target { return }
        link?.invalidate()
        link = nil
        destination = target
        startHeight = window.frame.height
        guard animated, toggled, window.isVisible,
              startHeight != target.height, window.frame.width == target.width,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            finishResize()
            return
        }
        fitLayers()
        startTime = CACurrentMediaTime()
        let display = displayLink(target:self, selector:#selector(step(_:)))
        link = display
        display.add(to:.main, forMode:.common)
    }

    @objc private func step(_ sender: CADisplayLink) {
        guard let window, window.isVisible else { finishResize(); return }
        let progress = min(1, max(0, (sender.targetTimestamp - startTime) / 0.20))
        guard progress < 1 else { finishResize(); return }
        let eased = 1 - pow(1 - progress, 3)
        let scale = window.backingScaleFactor
        let h = ((startHeight + (destination.height - startHeight) * eased) * scale).rounded() / scale
        var frame = destination
        frame.origin.y = destination.maxY - h
        frame.size.height = h
        if window.frame != frame { apply(frame) }
    }

    private func finishResize() {
        link?.invalidate()
        link = nil
        if model.closing { model.closing = false }
        apply(destination)
    }

    private func apply(_ frame: NSRect) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0
            context.allowsImplicitAnimation = false
            if window?.frame != frame { window?.setFrame(frame,display:false) }
            fitLayers()
            layoutSubtreeIfNeeded()
        }
    }
}
