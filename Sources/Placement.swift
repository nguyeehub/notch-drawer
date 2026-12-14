import Cocoa

struct Placement {
    let screen: CGRect
    let height: CGFloat

    // Restrict movement to the newly opened, top-edge popup belonging to this
    // specific menu extra. Never move regular app windows or existing panels.
    func center(pid:pid_t, excluding baseline:Set<CGWindowID>) {
        let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly,0) as? [[String:Any]] ?? []
        guard let candidate = list.first(where: { entry in
            guard entry["kCGWindowOwnerPID"] as? pid_t == pid,
                  let number = entry["kCGWindowNumber"] as? CGWindowID, !baseline.contains(number),
                  let layer = entry["kCGWindowLayer"] as? Int, layer > 0, layer != 25,
                  let bounds = entry["kCGWindowBounds"] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation:bounds) else { return false }
            return Layout.centeredOrigin(rect,screen:screen,barHeight:height) != nil
        }), let bounds = candidate["kCGWindowBounds"] as? NSDictionary,
           let rect = CGRect(dictionaryRepresentation:bounds),
           var point = Layout.centeredOrigin(rect,screen:screen,barHeight:height) else { return }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app,0.08)
        guard let windows = attribute(app,"AXWindows") as? [AXUIElement] else { return }
        for window in windows {
            AXUIElementSetMessagingTimeout(window,0.08)
            guard let current = frame(window),
                  abs(current.midX - rect.midX) < 3, abs(current.minY - rect.minY) < 3,
                  abs(current.width - rect.width) < 4, abs(current.height - rect.height) < 4,
                  let value = AXValueCreate(.cgPoint,&point) else { continue }
            var writable: DarwinBoolean = false
            if AXUIElementIsAttributeSettable(window,"AXPosition" as CFString,&writable) == .success && writable.boolValue {
                AXUIElementSetAttributeValue(window,"AXPosition" as CFString,value)
            }
            return
        }
    }
}
