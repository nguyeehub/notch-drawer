import Cocoa

func attribute(_ item: AXUIElement, _ key: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(item, key as CFString, &value) == .success else { return nil }
    return value
}

func frame(_ item: AXUIElement) -> CGRect? {
    guard let p = attribute(item, "AXPosition"), let s = attribute(item, "AXSize"),
          CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
    var pt = CGPoint.zero
    var size = CGSize.zero
    guard AXValueGetValue(p as! AXValue, .cgPoint, &pt),
          AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
    return CGRect(origin: pt, size: size)
}

struct Item: Identifiable {
    let id: String
    let native: Bool
    let pid: pid_t
    let element: AXUIElement
    let rect: CGRect
    let name: String
    let detail: String
    let hidden: Bool

    func activate(right: Bool) -> Bool {
        guard let current = frame(element), current.size != .zero else { return false }
        var actions: CFArray?
        AXUIElementCopyActionNames(element, &actions)
        let action = right ? "AXShowMenu" : "AXPress"
        if (actions as? [String] ?? []).contains(action) {
            let result = AXUIElementPerformAction(element, action as CFString)
            // A menu can block the owner's Accessibility response until dismissed.
            if result == .success || result == .cannotComplete { return true }
            if result != .actionUnsupported { return false }
        }
        // Only address the original process. Never click through to an unrelated window.
        let point = CGPoint(x: current.midX, y: current.midY)
        let button: CGMouseButton = right ? .right : .left
        guard let down = CGEvent(mouseEventSource: nil, mouseType: right ? .rightMouseDown : .leftMouseDown,
                                 mouseCursorPosition: point, mouseButton: button),
              let up = CGEvent(mouseEventSource: nil, mouseType: right ? .rightMouseUp : .leftMouseUp,
                               mouseCursorPosition: point, mouseButton: button) else { return false }
        for event in [down, up] {
            event.setIntegerValueField(.mouseEventClickState, value: 1)
            event.postToPid(pid)
        }
        return true
    }
}

func discover(_ apps: [(pid_t, String, String, Bool)], bars: [CGRect]) -> [Item] {
    let info = CGWindowListCopyWindowInfo(.optionAll, 0) as? [[String:Any]] ?? []
    let windows = info.compactMap { w -> BarWindow? in
        guard w["kCGWindowLayer"] as? Int == 25,
              let bounds = w["kCGWindowBounds"] as? NSDictionary,
              let rect = CGRect(dictionaryRepresentation: bounds), rect.width > 0, rect.height <= 60 else { return nil }
        return BarWindow(rect: rect, visible: w["kCGWindowIsOnscreen"] as? Bool ?? false)
    }
    var result = [Item]()
    var counts = [String:Int]()
    for (pid, name, bundle, native) in apps {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.12)
        guard let extras = attribute(app, "AXExtrasMenuBar"), CFGetTypeID(extras) == AXUIElementGetTypeID(),
              let children = attribute(extras as! AXUIElement, "AXChildren") as? [AXUIElement] else { continue }
        for child in children {
            AXUIElementSetMessagingTimeout(child, 0.3)
            guard let rect = frame(child), rect.width > 1, rect.width < 500,
                  rect.height > 0, rect.height <= 60 else { continue }
            let detail = ["AXDescription","AXTitle","AXHelp"].compactMap { attribute(child, $0) as? String }
                .first { !$0.isEmpty } ?? name
            let index = counts[bundle, default: 0]
            counts[bundle] = index + 1
            result.append(Item(id: "\(bundle)#\(index)", native: native, pid: pid, element: child, rect: rect, name: name, detail: detail,
                               hidden: Layout.hidden(rect, windows: windows, bars: bars)))
        }
    }
    return result.sorted { $0.rect.minX < $1.rect.minX }
}
