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
