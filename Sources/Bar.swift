import Cocoa

extension Shelf {
    func installBar() {
        let prefs = UserDefaults.standard
        let hasLayout = prefs.object(forKey:"NSStatusItem Preferred Position Divider") != nil
        // Both start at the same insertion point. macOS remembers later Command-drags.
        for key in ["Shelf", "Divider"] {
            let position = "NSStatusItem Preferred Position " + key
            if prefs.object(forKey: position) == nil { prefs.set(296.0, forKey: position) }
        }
        updateLauncher()
        // If the old launcher directly preceded the divider, take its slot
        // so removing the button doesn't expose the first hidden item.
        if status == nil, !prefs.bool(forKey:"migratedLauncher") {
            let old = prefs.double(forKey:"NSStatusItem Preferred Position Shelf")
            let gap = prefs.double(forKey:"NSStatusItem Preferred Position Divider") - old
            if (30...42).contains(gap) {
                prefs.set(old,forKey:"NSStatusItem Preferred Position Divider")
            }
            prefs.set(true,forKey:"migratedLauncher")
        }
        let divider = NSStatusBar.system.statusItem(withLength:14)
        divider.autosaveName = "Divider"
        self.divider = divider
        divider.button?.target = self
        divider.button?.action = #selector(showSetup)
        divider.button?.toolTip = "Everything to the left will hide"
        expandBar()
        model.setup = !hasLayout && !prefs.bool(forKey:"configured")
        if !model.setup {
            DispatchQueue.main.asyncAfter(deadline:.now() + 0.4) { [weak self] in
                guard let self, !model.setup else { return }
                collapseBar()
            }
        }
        model.arrange = { [weak self] in self?.showSetup() }
        model.finishSetup = { [weak self] in self?.completeSetup() }
    }

    func updateLauncher() {
        let needsLauncher = Layout.needsLauncher(notches: NSScreen.screens.map(notch), forceIcon: forceIcon)
        guard needsLauncher else {
            if let status {
                NSStatusBar.system.removeStatusItem(status)
                self.status = nil
            }
            return
        }
        guard status == nil else { return }
        let prefs = UserDefaults.standard
        let key = "NSStatusItem Preferred Position Shelf"
        let saved = prefs.double(forKey:key)
        let position = Layout.launcherPosition(saved:saved, divider:prefs.double(forKey:"NSStatusItem Preferred Position Divider"))
        if position != saved { prefs.set(position, forKey:key) }
        let icon = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        icon.autosaveName = "Shelf"
        status = icon
        icon.button?.image = LauncherIcon.image
        icon.button?.toolTip = "Notch Drawer • Right-click for settings and Quit"
        icon.button?.target = self
        icon.button?.action = #selector(iconClick)
        icon.button?.sendAction(on: [.leftMouseUp,.rightMouseUp])
    }

    func expandBar() {
        divider?.length = 14
        divider?.button?.isEnabled = true
        divider?.button?.title = "│"
        divider?.button?.setAccessibilityLabel("Notch Drawer divider")
    }

    @objc func showSetup() {
        model.setup = true
        endReveal()
        expandBar()
        openDefault()
    }

    @objc func completeSetup() {
        panel.orderOut(nil)
        collapseBar()
    }

    // Divider placement is independent of item discovery and Accessibility access.
    func collapseBar() {
        if let status {
            guard let edge = divider?.button?.window?.frame.maxX,
                  let icon = status.button?.window?.frame,
                  icon.midX >= edge, NSScreen.screens.contains(where: { $0.frame.intersects(icon) }) else {
                showSetup()
                model.message = "Move Notch Drawer to the right of the divider to keep the launcher visible."
                return
            }
        }
        model.setup = false
        model.message = ""
        UserDefaults.standard.set(true,forKey:"configured")
        divider?.button?.title = ""
        divider?.button?.isEnabled = false
        divider?.length = 10000
    }

    @MainActor @objc func iconClick() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            panel.orderOut(nil)
            let menu = NSMenu()
            func option(_ title:String,_ selector:Selector) {
                let item = menu.addItem(withTitle:title,action:selector,keyEquivalent:"")
                item.target = self
            }
            option("Open Notch Drawer",#selector(showDrawer))
            let input = menu.addItem(withTitle:"Keyboard Input",action:nil,keyEquivalent:"")
            input.submenu = inputMenu()
            option("Arrange Menu Bar…",#selector(showSetup))
            if model.setup { option("Finish Setup",#selector(completeSetup)) }
            let login = menu.addItem(withTitle:"Open at Login", action:#selector(toggleLogin), keyEquivalent:"")
            login.target = self
            login.state = LoginItem.enabled ? .on : .off
            menu.addItem(.separator())
            let updates = Updates.shared
            if !updates.installing {
                option("Check for Updates…", #selector(checkUpdates))
            } else {
                menu.addItem(withTitle:"Updating…",action:nil,keyEquivalent:"")
            }
            let automatic = menu.addItem(withTitle:"Automatically Check for Updates", action:#selector(toggleUpdates), keyEquivalent:"")
            automatic.target = self
            automatic.state = updates.automatic ? .on : .off
            menu.addItem(.separator())
            if !updates.installing { option("Quit Notch Drawer",#selector(quit)) }
            if let button = status?.button {
                menu.popUp(positioning:nil, at:NSPoint(x:0,y:button.bounds.maxY+3), in:button)
            }
            return
        }
        let p = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(p) }) { toggle(screen, x: p.x) }
    }

    @MainActor @objc func checkUpdates() { Updates.shared.check() }
    @MainActor @objc func toggleUpdates() { Updates.shared.automatic.toggle() }
    @objc func toggleLogin() { LoginItem.setEnabled(!LoginItem.enabled) }

    func inputMenu() -> NSMenu {
        let menu = NSMenu(title:"Keyboard Input")
        for source in KeyboardSource.enabled() {
            let item = menu.addItem(withTitle:source.name,action:#selector(changeInput(_:)),keyEquivalent:"")
            item.target = self
            item.representedObject = source.id
            item.state = source.selected ? .on : .off
        }
        if menu.items.isEmpty { menu.addItem(withTitle:"No keyboard inputs available",action:nil,keyEquivalent:"") }
        return menu
    }

    @objc func changeInput(_ sender:NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        panel.orderOut(nil)
        DispatchQueue.main.async {
            guard KeyboardSource.enabled().first(where: { $0.id == id })?.select() == true else {
                self.openDefault()
                self.model.message = "Couldn’t switch keyboard input."
                return
            }
        }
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
