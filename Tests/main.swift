import Cocoa
let cutout = CGRect(x:663,y:950,width:185,height:32)
precondition(!Layout.needsLauncher(notches:[cutout], forceIcon:false))
precondition(Layout.needsLauncher(notches:[.null], forceIcon:false))
precondition(Layout.needsLauncher(notches:[.null,cutout], forceIcon:false))
precondition(!Layout.needsLauncher(notches:[cutout,.null], forceIcon:false))
precondition(Layout.needsLauncher(notches:[cutout], forceIcon:true))
precondition(!Layout.needsLauncher(notches:[], forceIcon:false))
precondition(Layout.launcherPosition(saved:359,divider:358) < 358)
precondition(Layout.launcherPosition(saved:220,divider:358) == 220)
print("8 launcher and display checks passed")

// AppKit reports the collapsed divider as a wide window spanning offscreen.
let external = CGRect(x:0, y:0, width:2560, height:1440)
let collapsed = CGRect(x:-2944, y:1410, width:5016, height:30)
let smile = CGRect(x:2072, y:1410, width:38, height:30)
let misplaced = CGRect(x:1531, y:1410, width:38, height:30)
let expandedDivider = CGRect(x:2080, y:1410, width:30, height:30)
precondition(Layout.launcherPosition(saved:1129, divider:480) == 448)
precondition(Layout.launcherReachable(icon:smile, divider:collapsed, screens:[external]))
precondition(!Layout.launcherReachable(icon:misplaced, divider:expandedDivider, screens:[external]))
precondition(!Layout.launcherReachable(icon:nil, divider:collapsed, screens:[external]))
precondition(!Layout.launcherReachable(icon:smile, divider:.zero, screens:[external]))
precondition(!Layout.launcherReachable(icon:smile, divider:collapsed, screens:[]))
precondition(!Layout.launcherReachable(icon:smile.offsetBy(dx:2560,dy:0), divider:collapsed, screens:[external]))
precondition(Layout.launcherReachable(icon:smile.offsetBy(dx:-2560,dy:0), divider:collapsed.offsetBy(dx:-2560,dy:0), screens:[external.offsetBy(dx:-2560,dy:0)]))
print("8 display switch and launcher recovery checks passed")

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

let installed = URL(fileURLWithPath: "/Applications/Notch Drawer.app")
precondition(LoginItem.shouldRegister(url: installed, configured: false, status: .notFound))
precondition(LoginItem.shouldRegister(url: installed, configured: false, status: .notRegistered))
precondition(!LoginItem.shouldRegister(url: installed, configured: true, status: .notRegistered))
precondition(!LoginItem.shouldRegister(url: installed, configured: false, status: .requiresApproval))
precondition(!LoginItem.shouldRegister(url: installed, configured: false, status: .enabled))
precondition(!LoginItem.shouldRegister(url: URL(fileURLWithPath: "/tmp/Notch Drawer.app"), configured: false, status: .notRegistered))
let launch = NSAppleEventDescriptor(eventClass: AEEventClass(kCoreEventClass), eventID: AEEventID(kAEOpenApplication), targetDescriptor: nil, returnID: -1, transactionID: 0)
precondition(!LoginItem.isLoginLaunch(launch))
launch.setParam(NSAppleEventDescriptor(enumCode: OSType(keyAELaunchedAsLogInItem)), forKeyword: AEKeyword(keyAEPropData))
precondition(LoginItem.isLoginLaunch(launch))
print("8 login registration and launch checks passed")

func testUpdates() throws {
    let latest = Release(tag_name:"v0.10.0",draft:false,prerelease:false)
    let next = try latest.newer(than:"0.9.9")
    precondition(next == "0.10.0")
    for current in ["0.10.0","0.10.1","1.0.0"] {
        let result = try latest.newer(than:current)
        precondition(result == nil)
    }
    for release in [Release(tag_name:"v2.0.0", draft:true, prerelease:false),
                    Release(tag_name:"v2.0.0", draft:false, prerelease:true)] {
        let result = try release.newer(than:"1.0.0")
        precondition(result == nil)
    }
    for bad in ["1..0","2.0.0-beta","2.0.1;echo","-1.0.0",""] {
        precondition(Release.parts(bad) == nil)
    }
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? fm.removeItem(at:root) }
    let app = root.appendingPathComponent("Applications/Notch Drawer.app")
    let brew = root.appendingPathComponent("bin/brew")
    let link = root.appendingPathComponent("Caskroom/notch-drawer/0.1.3/notch-drawer-0.1.3/build/Notch Drawer.app")
    for folder in [brew.deletingLastPathComponent(), link.deletingLastPathComponent(), app.appendingPathComponent("Contents/MacOS")] {
        try fm.createDirectory(at:folder, withIntermediateDirectories:true)
    }
    let stub = "#!/bin/sh\necho \"$*\" >> \"$0.log\"\n"
    try stub.write(to:brew,atomically:true,encoding:.utf8)
    try fm.setAttributes([.posixPermissions:0o755],ofItemAtPath:brew.path)
    try fm.copyItem(at:brew,to:app.appendingPathComponent("Contents/MacOS/NotchDrawer"))
    func find(_ url:URL) -> BrewInstall? { BrewInstall.find(app:url,version:"0.1.3",roots:[root.path]) }
    precondition(find(app) == nil)
    try fm.createSymbolicLink(at:link,withDestinationURL:app)
    let cask = find(app)!
    precondition(!cask.formula)
    let info = ["CFBundleShortVersionString":"0.1.4","CFBundleIdentifier":"local.notchshelf.app"]
    try PropertyListSerialization.data(fromPropertyList:info,format:.xml,options:0).write(to:app.appendingPathComponent("Contents/Info.plist"))
    try cask.upgrade(to:"0.1.4")
    let log = try String(contentsOfFile:brew.path + ".log",encoding:.utf8)
    precondition(log == "update\nupgrade --cask nguyeehub/tap/notch-drawer\n")
    do { try cask.upgrade(to:"1.0.0"); fatalError("Accepted an outdated installation") }
    catch CocoaError.fileReadCorruptFile {}
    let opt = root.appendingPathComponent("opt/notch-drawer/libexec/Notch Drawer.app")
    try fm.createDirectory(at:opt,withIntermediateDirectories:true)
    precondition(find(opt)?.formula == true)
    print("Update version, channel, Homebrew routing and verification checks passed")
}
try testUpdates()
