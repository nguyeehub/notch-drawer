import Cocoa

// Load template artwork from the user's installed apps. No app artwork is
// distributed with Notch Drawer, and no executable code is loaded from a bundle.
enum Glyphs {
    static let cache = NSCache<NSString, NSImage>()

    static func image(_ item: Item) -> NSImage {
        let app = NSRunningApplication(processIdentifier:item.pid)
        let url = app?.bundleURL
        let key = "\(item.pid)-\(item.id)" as NSString
        if let image = cache.object(forKey:key) { return image }
        let result = artwork(url: url, appIcon: app?.icon)
        cache.setObject(result, forKey:key)
        return result
    }

    static func template(_ url:URL) -> NSImage? {
        guard let bundle = Bundle(url:url), let resources = bundle.resourceURL else { return nil }
        if bundle.bundleIdentifier == "com.granola.app" {
            return NSImage(contentsOf:resources.appendingPathComponent("icons/iconTemplate@2x.png"))
        }
        if bundle.bundleIdentifier == "com.tinyspeck.slackmacgap" {
            return slack(resources)
        }
        for name in ["chatgptTemplate","StatusBarMenuImage","menubarIcon","MenuBarIcon","StatusBarIcon","StatusItemIcon","TrayIconTemplate","StatusBarIconTemplate","MenuBarIconTemplate","iconTemplate"] {
            if let image = bundle.image(forResource:name), image.size.width > 0, image.size.height > 0,
               image.size.width <= 72, image.size.height <= 72 {
                return image.copy() as? NSImage
            }
        }
        return nil
    }

    private static func slack(_ root:URL) -> NSImage? {
        #if arch(arm64)
        let arch = "arm64"
        #else
        let arch = "x64"
        #endif
        return NSImage(contentsOf:root.appendingPathComponent("app-\(arch).asar.unpacked/dist/resources/macos-menubar-icon-Template@2x.png"))
    }

    static func artwork(url: URL?, appIcon: @autoclosure () -> NSImage?) -> NSImage {
        if let glyph = url.flatMap(template) {
            glyph.isTemplate = true
            return glyph
        }
        let icon = appIcon() ?? url.map { NSWorkspace.shared.icon(forFile: $0.path) }
        if let copy = icon?.copy() as? NSImage {
            copy.isTemplate = false
            return copy
        }
        return NSImage(systemSymbolName: "app", accessibilityDescription: nil) ?? NSImage()
    }
}
