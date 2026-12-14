import Cocoa
import SwiftUI

final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
}

final class Shelf: NSObject, NSApplicationDelegate {
    let model = Model()
    let panel = Panel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    var status: NSStatusItem?
    var monitors = [Any]()
    let worker = DispatchQueue(label: "local.notchshelf.discovery", qos: .userInitiated)
    var forceIcon = CommandLine.arguments.contains("--icon")
    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        let host = NSHostingView(rootView: Drawer(model: model))
        host.sizingOptions = []
        host.autoresizingMask = [.width, .height]
        if let glass = NSClassFromString("NSGlassEffectView") as? NSView.Type,
           glass.instancesRespond(to: NSSelectorFromString("setContentView:")) {
            let view = glass.init(frame: .zero)
            if view.responds(to: NSSelectorFromString("setCornerRadius:")) {
                view.setValue(24.0, forKey: "cornerRadius")
            }
            view.setValue(host, forKey: "contentView")
            panel.contentView = view
        } else {
            let view = NSVisualEffectView()
            view.material = .popover
            view.state = .active
            view.wantsLayer = true
            view.layer?.cornerRadius = 23
            view.layer?.masksToBounds = true
            view.addSubview(host)
            panel.contentView = view
        }
        model.refresh = { [weak self] in self?.reload() }
        model.choose = { [weak self] item, right in
            guard let self else { return }
            panel.orderOut(nil)
            worker.async {
                if !item.activate(right: right) {
                    DispatchQueue.main.async {
                        self.model.message = "Item unavailable. Refresh and try again."
                        self.panel.makeKeyAndOrderFront(nil)
                    }
                }
            }
        }
        configure()
        NotificationCenter.default.addObserver(self, selector: #selector(configure), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown,.rightMouseDown,.otherMouseDown], handler: { [weak self] e in
            guard let self else { return }
            let pt = NSEvent.mouseLocation
            if !forceIcon, e.type == .leftMouseDown, let s = NSScreen.screens.first(where: { self.notch($0).contains(pt) }) {
                toggle(s, x: s.frame.midX)
            } else { panel.orderOut(nil) }
        }) { monitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: [.keyDown,.leftMouseDown,.rightMouseDown], handler: { [weak self] event in
            guard let self else { return event }
            if event.type == .keyDown && event.keyCode == 53 {
                panel.orderOut(nil)
                return nil
            }
            if event.window !== panel && event.window !== status?.button?.window { panel.orderOut(nil) }
            return event
        }) { monitors.append(local) }
        openDefault()
    }
    func notch(_ s: NSScreen) -> CGRect {
        guard let left = s.auxiliaryTopLeftArea, let right = s.auxiliaryTopRightArea else { return .null }
        return CGRect(x: left.maxX, y: left.minY, width: right.minX-left.maxX, height: left.height)
    }
    @objc func configure() {
        panel.orderOut(nil)
        if forceIcon || NSScreen.screens.contains(where: { self.notch($0).isNull }) {
            guard status == nil else { return }
            status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            let button = status?.button
            button?.image = NSImage(systemSymbolName: "rectangle.topthird.inset.filled", accessibilityDescription: "NotchShelf")
            button?.target = self
            button?.action = #selector(iconClick)
            button?.toolTip = "NotchShelf"
        } else if let old = status { NSStatusBar.system.removeStatusItem(old); status = nil }
    }
    @objc func iconClick() {
        let p = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(p) }) { toggle(screen, x: p.x) }
    }
    func openDefault() {
        guard let s = NSScreen.main else { return }
        panel.orderOut(nil)
        toggle(s, x: status?.button?.window?.frame.midX ?? s.frame.midX)
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openDefault()
        return true
    }
    func toggle(_ s: NSScreen, x: CGFloat) {
        if panel.isVisible { panel.orderOut(nil); return }
        reload()
        let top = s.frame.maxY - max(s.safeAreaInsets.top, NSStatusBar.system.thickness)
        let target = Layout.panel(anchor: CGPoint(x:x,y:top), width: 462, height: model.trusted ? 286 : 168, screen: s.frame)
        let animate = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        panel.setFrame(target.offsetBy(dx:0, dy:animate ? 15 : 0), display: true)
        panel.alphaValue = animate ? 0 : 1
        panel.makeKeyAndOrderFront(nil)
        if animate {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.18
                context.timingFunction = CAMediaTimingFunction(name:.easeOut)
                panel.animator().setFrame(target, display:true)
                panel.animator().alphaValue = 1
            }
        }
    }
    func reload() {
        model.message = ""
        model.trusted = AXIsProcessTrusted()
        guard model.trusted, !model.scanning else { return }
        model.scanning = true
        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.processIdentifier != getpid() && $0.activationPolicy != .prohibited
        }.map { ($0.processIdentifier, $0.localizedName ?? "Menu") }
        let height = NSScreen.screens.first?.frame.maxY ?? 0
        let bars = NSScreen.screens.map { s in
            let start = s.auxiliaryTopRightArea?.minX ?? s.frame.minX
            return CGRect(x:start, y:height-s.frame.maxY, width:s.frame.maxX-start, height: max(40,s.safeAreaInsets.top))
        }
        worker.async {
            let found = discover(apps, bars: bars)
            DispatchQueue.main.async {
                self.model.items = found
                self.model.scanning = false
            }
        }
    }
}
let app = NSApplication.shared
let delegate = Shelf()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
