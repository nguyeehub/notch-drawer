import Cocoa

// Only compare window IDs and bounds. Never read window titles or screen contents.
func visiblePanels(of pid: pid_t) -> Set<CGWindowID> {
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements], 0) as? [[String:Any]] ?? []
    return Set(windows.compactMap { entry in
        guard entry["kCGWindowOwnerPID"] as? pid_t == pid,
              let bounds = entry["kCGWindowBounds"] as? NSDictionary,
              let rect = CGRect(dictionaryRepresentation:bounds), rect.height > 35, rect.width > 35
        else { return nil }
        return entry["kCGWindowNumber"] as? CGWindowID
    })
}

extension Shelf {
    func endReveal() {
        activationID = UUID()
        if revealing {
            revealing = false
            if !model.setup { collapseBar() }
        }
    }

    func activate(_ item: Item, right: Bool) {
        panel.orderOut(nil)
        let token = UUID()
        activationID = token
        let temporary = !model.setup && (item.hidden || revealing)
        let display = panel.screen ?? NSScreen.main
        var placement: Placement?
        if temporary {
            revealing = true
            if let display, let area = display.auxiliaryTopRightArea,
               !NSEvent.modifierFlags.contains(.option) {
                divider?.length = Layout.anchorWidth(rightArea:area.width)
                let y = (NSScreen.screens.first?.frame.maxY ?? 0) - display.frame.maxY
                placement = Placement(screen:CGRect(x:display.frame.minX,y:y,width:display.frame.width,height:display.frame.height),
                                      height:display.safeAreaInsets.top)
            } else {
                divider?.length = 0
            }
        }
        let anchor = placement
        let screens = NSScreen.screens.map(\.frame)
        worker.asyncAfter(deadline:.now() + (temporary ? 0.18 : 0)) {
            var ready = false
            for _ in 0..<(temporary ? 12 : 1) {
                if let rect = frame(item.element), screens.contains(where: { rect.midX >= $0.minX && rect.midX < $0.maxX }) {
                    ready = true
                    break
                }
                Thread.sleep(forTimeInterval:0.05)
            }
            DispatchQueue.main.async {
                guard self.activationID == token else { return }
                guard ready else { self.unavailable(); return }
                self.worker.async {
                    let watch = PopupWatch(temporary ? visiblePanels(of:item.pid) : [])
                    let sent = item.activate(right:right)
                    DispatchQueue.main.async {
                        guard self.activationID == token else { return }
                        guard sent else { self.unavailable(); return }
                        if temporary {
                            if let anchor {
                                self.worker.asyncAfter(deadline:.now()+0.08) {
                                    anchor.center(pid:item.pid,excluding:watch.baseline)
                                }
                            }
                            self.observe(item.pid, token:token, watch:watch, start:ProcessInfo.processInfo.systemUptime)
                        }
                    }
                }
            }
        }
    }

    private func observe(_ pid:pid_t, token:UUID, watch:PopupWatch, start:Double) {
        DispatchQueue.main.asyncAfter(deadline:.now()+0.2) { [weak self] in
            guard let self, token == activationID, revealing else { return }
            worker.async {
                let windows = visiblePanels(of:pid)
                DispatchQueue.main.async {
                    guard token == self.activationID else { return }
                    var next = watch
                    if next.finished(windows, elapsed:ProcessInfo.processInfo.systemUptime-start) {
                        self.endReveal()
                    } else {
                        self.observe(pid, token:token, watch:next, start:start)
                    }
                }
            }
        }
    }

    private func unavailable() {
        endReveal()
        model.message = "Couldn’t reach this menu. Try Refresh or Arrange Menu Bar."
        panel.makeKeyAndOrderFront(nil)
    }
}
