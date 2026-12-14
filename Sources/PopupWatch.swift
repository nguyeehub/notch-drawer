import Cocoa

struct PopupWatch {
    let baseline: Set<CGWindowID>
    private var appeared = false
    private var missing = 0
    init(_ baseline: Set<CGWindowID>) { self.baseline = baseline }

    mutating func finished(_ windows: Set<CGWindowID>, elapsed: Double) -> Bool {
        if !windows.isSubset(of:baseline) {
            appeared = true
            missing = 0
        } else {
            missing += 1
        }
        // Give delayed menus time to appear and submenus time to replace their parent.
        return (appeared ? missing >= 2 : elapsed >= 2.5) || elapsed >= 120
    }
}
