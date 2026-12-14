import Cocoa
import SwiftUI

// Standalone smoke test. Events are delivered only to the fixture views.
@main struct Interaction {
    @MainActor static func main() {
        let suite = "NotchShelf-Interaction-" + UUID().uuidString
        let isolated = UserDefaults(suiteName: suite)!
        defer { isolated.removePersistentDomain(forName: suite) }
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let panel = NSPanel(contentRect:CGRect(x:30,y:50,width:332,height:95),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        let model = Model(defaults: isolated)
        model.order = ShelfOrder()
        model.trusted = true
        model.update(["One","Two","Three"].map { name in
            Item(id:name,native:false,pid:getpid(),element:AXUIElementCreateApplication(getpid()),
                 rect:.zero,name:name,detail:name,hidden:false)
        })
        let host = NSHostingView(rootView:Drawer(model:model))
        host.sizingOptions = []
        panel.contentView = host
        model.resize = { size in panel.setContentSize(size) }
        panel.orderFrontRegardless()
        func wait(_ duration:Double) { CFRunLoopRunInMode(.defaultMode, duration, false) }
        func target(_ id:String?) -> ClickArea.Target {
            model.targets.allObjects.first { $0.item?.id == id && $0.window === panel && !$0.visibleRect.isEmpty }!
        }
        func event(_ type:NSEvent.EventType, _ target:ClickArea.Target, offset:CGFloat = 0) -> NSEvent {
            let point = target.convert(NSPoint(x:target.bounds.midX+offset,y:target.bounds.midY),to:nil)
            return NSEvent.mouseEvent(with:type,location:point,modifierFlags:[],timestamp:ProcessInfo.processInfo.systemUptime,
                                     windowNumber:panel.windowNumber,context:nil,eventNumber:1,clickCount:1,pressure:1)!
        }
        func drag(_ from:String, _ to:String?) {
            let view = target(from)
            view.mouseDown(with:event(.leftMouseDown,view))
            wait(0.4)
            precondition(model.dragging == from)
            let destination = target(to)
            view.mouseDragged(with:event(.leftMouseDragged,destination,offset:-10))
            view.mouseUp(with:event(.leftMouseUp,destination,offset:-10))
            wait(0.1)
        }
        wait(0.35)
        drag("Three","One")
        precondition(model.order.main == ["Three","One","Two"])
        drag("Two",nil)
        precondition(model.order.hidden == ["Two"])
        let header = target(nil)
        header.mouseDown(with:event(.leftMouseDown,header))
        header.mouseUp(with:event(.leftMouseUp,header))
        wait(0.15)
        precondition(model.expanded)
        precondition(panel.frame.height == 138)
        drag("Two","Three")
        precondition(model.order.main == ["Two","Three","One"] && model.order.hidden.isEmpty)
        precondition(ShelfOrder.load(isolated) == model.order)
        print("Long press, reorder, hide, expand, restore and persist passed")
        panel.orderOut(nil)
    }
}
