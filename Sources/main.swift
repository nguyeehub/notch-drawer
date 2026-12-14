import Cocoa
import SwiftUI

final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
}

final class Shelf: NSObject, NSApplicationDelegate {
    let model = Model()
    let panel = Panel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    var status: NSStatusItem?
    var divider: NSStatusItem?
    var activationID = UUID()
    var revealing = false
    var monitors = [Any]()
    let worker = DispatchQueue(label: "local.notchshelf.discovery", qos: .userInitiated)
    var forceIcon = CommandLine.arguments.contains("--icon")
    func applicationDidFinishLaunching(_ notification: Notification) {
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        let host = NSHostingView(rootView: Drawer(model: model))
        host.sizingOptions = []
        host.autoresizingMask = [.width, .height]
        let shell = NSView(frame:NSRect(origin:.zero,size:model.layout.size))
        shell.wantsLayer = true
        shell.layer?.backgroundColor = NSColor.clear.cgColor
        shell.layer?.cornerRadius = 21
        shell.layer?.cornerCurve = .continuous
        shell.layer?.masksToBounds = true
        panel.contentView = shell
        host.frame = shell.bounds
        if let glass = NSClassFromString("NSGlassEffectView") as? NSView.Type,
           glass.instancesRespond(to: NSSelectorFromString("setContentView:")) {
            let view = glass.init(frame: shell.bounds)
            if view.responds(to: NSSelectorFromString("setCornerRadius:")) {
                view.setValue(21.0, forKey: "cornerRadius")
            }
            view.setValue(host, forKey: "contentView")
            view.autoresizingMask = [.width,.height]
            shell.addSubview(view)
        } else {
            let view = NSVisualEffectView(frame:shell.bounds)
            view.material = .popover
            view.state = .active
            view.wantsLayer = true
            view.layer?.cornerRadius = 21
            view.layer?.masksToBounds = true
            view.addSubview(host)
            view.autoresizingMask = [.width,.height]
            shell.addSubview(view)
        }
        model.resize = { [weak self] size in
            guard let self, panel.isVisible, let screen = panel.screen else { return }
            let old = panel.frame
            let frame = Layout.panel(anchor: CGPoint(x:old.midX,y:old.maxY+5),
                                     width:size.width,height:size.height,screen:screen.frame)
            panel.setFrame(frame,display:true)
        }
        model.refresh = { [weak self] in
            guard let self else { return }
            if model.trusted != AXIsProcessTrusted() { openDefault() }
            else { reload() }
        }
        model.choose = { [weak self] item, right in self?.activate(item, right:right) }
        model.keyboard = { [weak self] in
            guard let self else { return }
            inputMenu().popUp(positioning:nil, at:NSEvent.mouseLocation, in:nil)
        }
        installBar()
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
                for target in model.targets.allObjects { target.reset() }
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
    }
    func openDefault() {
        guard let s = NSScreen.main else { return }
        panel.orderOut(nil)
        toggle(s, x: notch(s).isNull ? (status?.button?.window?.frame.midX ?? s.frame.midX) : s.frame.midX)
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openDefault()
        return true
    }
    func toggle(_ s: NSScreen, x: CGFloat) {
        if panel.isVisible { panel.orderOut(nil); return }
        endReveal()
        model.expanded = false
        reload()
        present(s,x:x)
    }
    func present(_ s:NSScreen, x:CGFloat) {
        let top = s.frame.maxY - max(s.safeAreaInsets.top, NSStatusBar.system.thickness)
        let target = Layout.panel(anchor: CGPoint(x:x,y:top), width:model.layout.size.width, height:model.layout.size.height, screen: s.frame)
        let animate = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        panel.setFrame(target, display: true)
        panel.alphaValue = animate ? 0 : 1
        panel.makeKeyAndOrderFront(nil)
        if animate {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.18
                context.timingFunction = CAMediaTimingFunction(name:.easeOut)
                panel.animator().alphaValue = 1
            }
        }
    }
    func reload() {
        model.message = ""
        model.trusted = AXIsProcessTrusted()
        guard model.trusted else { return }
        guard !model.scanning else { return }
        model.scanning = true
        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.processIdentifier != getpid() && $0.activationPolicy != .prohibited
        }.map { app in
            (app.processIdentifier, app.localizedName ?? "Menu",
             app.bundleIdentifier ?? app.bundleURL?.path ?? app.localizedName ?? String(app.processIdentifier),
             ShelfOrder.isSystem(app.bundleIdentifier,path:app.bundleURL?.path))
        }
        let height = NSScreen.screens.first?.frame.maxY ?? 0
        let bars = NSScreen.screens.map { s in
            let start = s.auxiliaryTopRightArea?.minX ?? s.frame.minX
            return CGRect(x:start, y:height-s.frame.maxY, width:s.frame.maxX-start, height: max(40,s.safeAreaInsets.top))
        }
        worker.async {
            let found = discover(apps, bars: bars)
            DispatchQueue.main.async {
                self.model.update(found)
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
