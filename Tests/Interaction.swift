import Cocoa
import SwiftUI

// Standalone smoke test. Events are delivered only to the fixture views.
@main struct Interaction {
    @MainActor static func main() {
        let suite = "Notch Drawer-Interaction-" + UUID().uuidString
        let isolated = UserDefaults(suiteName: suite)!
        defer { isolated.removePersistentDomain(forName: suite) }
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let panel = NSPanel(contentRect:CGRect(x:30,y:400,width:332,height:95),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        let model = Model(defaults: isolated)
        model.order = ShelfOrder()
        model.trusted = true
        model.update(["One","Two","Three"].map { name in
            Item(id:name,native:false,pid:getpid(),element:AXUIElementCreateApplication(getpid()),
                 rect:.zero,name:name,detail:name,hidden:false)
        })
        let content = PanelContent(model:model)
        panel.contentView = content
        model.resize = { size in
            DispatchQueue.main.async {
                let size = model.layout.size
                content.resize(to:CGRect(x:30,y:495-size.height,width:size.width,height:size.height),animated:true)
            }
        }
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
        func checkMotion(opening:Bool) {
            var last = panel.frame.height
            var positions = Set<CGFloat>()
            for _ in 0..<32 {
                wait(0.01)
                let height = panel.frame.height
                let tile = target("Three")
                let top = panel.frame.maxY
                let tileY = panel.convertToScreen(tile.convert(tile.bounds,to:nil)).maxY
                let buttonY = panel.convertToScreen(header.convert(header.bounds,to:nil)).maxY
                precondition(top == 495 && tileY == 485 && buttonY == 436)
                precondition(opening ? height >= last : height <= last)
                positions.insert(height)
                last = height
            }
            if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                precondition(positions.count > 2)
            }
        }
        checkMotion(opening:true)
        model.toggleHidden()
        checkMotion(opening:false)
        print("64 motion samples passed with stationary icons, button and top edge")
        model.toggleHidden()
        wait(0.06)
        model.toggleHidden()
        wait(0.05)
        model.toggleHidden()
        wait(0.32)
        precondition(model.expanded)
        precondition(panel.frame.height == 138)
        drag("Two","Three")
        precondition(model.order.main == ["Two","Three","One"] && model.order.hidden.isEmpty)
        precondition(ShelfOrder.load(isolated) == model.order)
        let samples = (0..<15).map { i in Item(id:"sample-\(i)",native:false,pid:getpid(),
            element:AXUIElementCreateApplication(getpid()),rect:.zero,name:"Sample",detail:"Sample",hidden:false) }
        for i in 0..<20 {
            if i % 3 == 0 { panel.orderOut(nil) }
            model.update(Array(samples.prefix([7,8,11,3,7][i % 5])))
            model.expanded = i % 2 == 0
            if !panel.isVisible { panel.orderFrontRegardless() }
            wait(0.27)
            let bounds = content.bounds
            precondition(bounds.size == model.layout.size)
            precondition(content.host.frame == bounds && content.backdrop.frame == bounds)
            for view in model.targets.allObjects where view.window === panel {
                let rect = view.convert(view.bounds,to:content)
                precondition(rect.minY >= 9 && rect.maxY <= bounds.height - 9)
            }
        }
        print("20 panel resize and clipping checks passed")
        print("Long press, reorder, hide, expand, restore and persist passed")
        panel.orderOut(nil)
    }
}
