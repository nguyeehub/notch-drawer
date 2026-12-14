import Cocoa

extension Shelf {
    func installBar() {
        let prefs = UserDefaults.standard
        // Both start at the same insertion point. macOS remembers later Command-drags.
        for key in ["Shelf", "Divider"] {
            let position = "NSStatusItem Preferred Position " + key
            if prefs.object(forKey: position) == nil { prefs.set(296.0, forKey: position) }
        }
        let icon = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        icon.autosaveName = "Shelf"
        status = icon
        icon.button?.image = NSImage(systemSymbolName:"rectangle.topthird.inset.filled",accessibilityDescription:"NotchShelf")
        icon.button?.toolTip = "NotchShelf • Right-click for settings and Quit"
        icon.button?.target = self
        icon.button?.action = #selector(iconClick)
        icon.button?.sendAction(on: [.leftMouseUp,.rightMouseUp])
        let divider = NSStatusBar.system.statusItem(withLength:14)
        divider.autosaveName = "Divider"
        self.divider = divider
        divider.button?.target = self
        divider.button?.action = #selector(showSetup)
        divider.button?.toolTip = "Apps on the left • macOS and NotchShelf on the right"
        expandBar()
        model.setup = !prefs.bool(forKey:"configured")
        model.finishSetup = { [weak self] in self?.completeSetup() }
    }

    func expandBar() {
        divider?.length = 14
        divider?.button?.isEnabled = true
        divider?.button?.title = "│"
        divider?.button?.setAccessibilityLabel("NotchShelf divider")
    }

    @objc func showSetup() {
        model.setup = true
        expandBar()
        openDefault()
    }

    @objc func completeSetup() {
        guard AXIsProcessTrusted() else { openDefault(); return }
        guard !model.scanning else { return }
        panel.orderOut(nil)
        model.setup = false
        reload()
    }

    func checkBar(_ found: [Item]) {
        guard !model.setup, let edge = divider?.button?.window?.frame.maxX,
              let icon = status?.button?.window?.frame, let screen = NSScreen.screens.first else { return }
        let native = found.filter { $0.native && $0.rect.midX < edge && $0.rect.minX >= screen.frame.minX }
        let remaining = found.filter { !$0.native && $0.rect.midX > edge && $0.rect.midX < screen.frame.maxX }
        if icon.midX < edge || !screen.frame.intersects(icon) || !native.isEmpty || !remaining.isEmpty {
            model.setup = true
            expandBar()
            if icon.midX < edge || !screen.frame.intersects(icon) {
                model.message = "Move NotchShelf to the right of the divider."
            } else if !native.isEmpty {
                let names = native.prefix(3).map { $0.name == "TextInputMenuAgent" ? "Input menu" : String($0.detail.prefix(26)) }
                model.message = "Move right  •  " + names.joined(separator:", ")
            } else {
                model.message = "Move left  •  " + remaining.prefix(3).map(\.name).joined(separator:", ")
            }
            if !panel.isVisible, let s = NSScreen.main { present(s,x:s.frame.midX) }
            return
        }
        UserDefaults.standard.set(true,forKey:"configured")
        divider?.button?.title = ""
        divider?.button?.isEnabled = false
        divider?.length = 10000
    }

    @objc func iconClick() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            panel.orderOut(nil)
            let menu = NSMenu()
            func option(_ title:String,_ selector:Selector) {
                let item = menu.addItem(withTitle:title,action:selector,keyEquivalent:"")
                item.target = self
            }
            option("Open NotchShelf",#selector(showDrawer))
            option("Arrange Menu Bar…",#selector(showSetup))
            if model.setup { option("Finish Setup",#selector(completeSetup)) }
            menu.addItem(.separator())
            option("Quit NotchShelf",#selector(quit))
            if let button = status?.button {
                menu.popUp(positioning:nil, at:NSPoint(x:0,y:button.bounds.maxY+3), in:button)
            }
            return
        }
        let p = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(p) }) { toggle(screen, x: p.x) }
    }

    @objc func showDrawer() { openDefault() }
    @objc func quit() { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) {
        let prefs = UserDefaults.standard
        let keys = ["Shelf","Divider"].map { "NSStatusItem Preferred Position " + $0 }
        let positions = keys.map { prefs.object(forKey:$0) }
        if let divider {
            divider.length = 14
            NSStatusBar.system.removeStatusItem(divider)
        }
        if let status { NSStatusBar.system.removeStatusItem(status) }
        for (key, value) in zip(keys,positions) {
            if let value { prefs.set(value, forKey:key) }
        }
    }
}
