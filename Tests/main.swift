import Cocoa
let bar = CGRect(x: 860, y: 0, width: 652, height: 33)
let icon = CGRect(x: 866, y: 0, width: 44, height: 33)
func hidden(_ x: CGFloat, _ visible: Bool) -> Bool {
    Layout.hidden(CGRect(x: x, y: 0, width: 44, height: 33),
                  windows: [BarWindow(rect: icon, visible: visible)], bars: [bar])
}
precondition(hidden(-4313, false))
precondition(hidden(866, false))
precondition(!hidden(866, true))
precondition(hidden(750, true))
let display = CGRect(x: -1440, y: 0, width: 1440, height: 900)
for x in [-1440, -720, -5] {
    let frame = Layout.panel(anchor: CGPoint(x: x, y: 876), width: 420, height: 164, screen: display)
    precondition(display.contains(frame) && frame.maxY == 871)
}
print("7 layout and overflow checks passed")

var order = ShelfOrder()
order.include(["A","B","C","A"])
precondition(order.main == ["A","B","C"])
order.move("C", toHidden: false, target: "A", after: false)
precondition(order.main == ["C","A","B"])
order.move("C", toHidden: true, target: nil, after: false)
order.move("B", toHidden: true, target: "C", after: false)
precondition(order.hidden == ["B","C"] && order.main == ["A"])
let suite = "test-" + UUID().uuidString
let store = UserDefaults(suiteName: suite)!
order.save(store)
precondition(ShelfOrder.load(store) == order)
store.removePersistentDomain(forName: suite)
order.include(["B","D","C"])
precondition(order.main == ["A","D"] && order.hidden == ["B","C"])
order.move("B", toHidden: false, target: "A", after: true)
precondition(order.main == ["A","B","D"] && order.hidden == ["C"])
precondition(ShelfOrder.isSystem("com.apple.controlcenter",path:nil))
precondition(ShelfOrder.isSystem(nil,path:"/System/Library/CoreServices/Input.app"))
precondition(!ShelfOrder.isSystem("com.example.app",path:"/Applications/Example.app"))
print("9 ordering, persistence and native filtering checks passed")

var watch = PopupWatch([1])
precondition(!watch.finished([1],elapsed:0.2))
precondition(!watch.finished([1,2],elapsed:1))
precondition(!watch.finished([1,2],elapsed:10))
precondition(!watch.finished([1],elapsed:10.2))
precondition(!watch.finished([1,3],elapsed:10.4))
precondition(!watch.finished([1],elapsed:10.6))
precondition(watch.finished([1],elapsed:10.8))
var noPopup = PopupWatch([])
precondition(noPopup.finished([],elapsed:2.6))
print("8 menu timing and dismissal checks passed")

let mainDisplay = CGRect(x:0,y:0,width:1512,height:982)
precondition(Layout.anchorWidth(rightArea:664) == 500)
precondition(Layout.centeredOrigin(CGRect(x:0,y:28,width:402,height:601),screen:mainDisplay,barHeight:32) == CGPoint(x:555,y:35))
precondition(Layout.centeredOrigin(CGRect(x:100,y:200,width:400,height:400),screen:mainDisplay,barHeight:32) == nil)
precondition(Layout.centeredOrigin(CGRect(x:0,y:0,width:1512,height:982),screen:mainDisplay,barHeight:32) == nil)
print("4 notch placement checks passed")

func compact(_ n:Int,_ hidden:Int = 4,_ expanded:Bool = false) -> DrawerSize {
    DrawerSize(primary:n,hidden:hidden,expanded:expanded,setup:false,trusted:true,message:false)
}
precondition(compact(7).size == CGSize(width:332,height:95))
precondition(compact(7,12).size == compact(7).size)
precondition(compact(7,4,true).size.height == 138)
precondition(compact(10).size.height == 95)
precondition(compact(11).size.height == 133)
precondition(compact(50).size.height == compact(40).size.height)
precondition(compact(0,7,true).size.height == 138)
print("7 compact sizing checks passed")

let sampleIcon = NSImage(size: NSSize(width: 32, height: 32))
sampleIcon.isTemplate = true
let fallback = Glyphs.artwork(url: nil, appIcon: sampleIcon)
precondition(!fallback.isTemplate && fallback.size == sampleIcon.size)
precondition(sampleIcon.isTemplate && fallback !== sampleIcon)
print("2 icon fallback checks passed")
precondition(compact(7,12,true).size.width == compact(7,12).size.width)
precondition(compact(7,12,true).rows(12) == 2)
print("Hidden keeps the same width and wraps extra items")
