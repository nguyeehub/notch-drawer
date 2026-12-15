import Cocoa
import SwiftUI

final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
}

final class Shelf: NSObject, NSApplicationDelegate {
    let model = Model()
    private var pendingResize = false
    private var anchor: CGPoint = .zero
    let panel = Panel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    var status: NSStatusItem?
    var divider: NSStatusItem?
    var activationID = UUID()
    var revealing = false
    var monitors = [Any]()
    let worker = DispatchQueue(label: "local.notchdrawer.discovery", qos: .userInitiated)
    var forceIcon = CommandLine.arguments.contains("--icon")
    func applicationDidFinishLaunching(_ notification: Notification) {
        let loginLaunch = LoginItem.isLoginLaunch(NSAppleEventManager.shared().currentAppleEvent)
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.contentView = PanelContent(model: model)
        model.resize = { [weak self] _ in self?.scheduleResize() }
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
        if !loginLaunch { openDefault() }
        LoginItem.configureOnce()
        Updates.shared.schedule()
    }
    func notch(_ s: NSScreen) -> CGRect {
        guard let left = s.auxiliaryTopLeftArea, let right = s.auxiliaryTopRightArea else { return .null }
        return CGRect(x: left.maxX, y: left.minY, width: right.minX-left.maxX, height: left.height)
    }
    @objc func configure() {
        panel.orderOut(nil)
        let hadLauncher = status != nil
        updateLauncher()
        // Check the new button after AppKit has placed it, just as at launch.
        if !hadLauncher, let launcher = status {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                guard let self, status === launcher, !model.setup, !revealing else { return }
                collapseBar()
            }
        }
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
        model.closing = false
        model.expanded = false
        reload()
        present(s,x:x)
    }
    private func scheduleResize() {
        // SwiftUI can publish several sizes in one layout pass. Apply only the
        // latest one, outside that pass, so a stale resize cannot win on reopen.
        guard !pendingResize else { return }
        pendingResize = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            pendingResize = false
            guard panel.isVisible, let screen = panel.screen else { return }
            fitPanel(on:screen, animated:true)
        }
    }
    private func fitPanel(on screen:NSScreen, animated:Bool = false) {
        let size = model.layout.size
        let target = Layout.panel(anchor:anchor, width:size.width, height:size.height, screen:screen.frame)
        (panel.contentView as? PanelContent)?.resize(to:target,animated:animated)
    }
    func present(_ s:NSScreen, x:CGFloat) {
        let top = s.frame.maxY - max(s.safeAreaInsets.top, NSStatusBar.system.thickness)
        anchor = CGPoint(x:x,y:top)
        fitPanel(on:s)
        let animate = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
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
