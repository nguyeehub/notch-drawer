import Cocoa

struct Release: Decodable {
    let tag_name: String
    let draft: Bool
    let prerelease: Bool

    static func parts(_ text: String) -> [Int]? {
        let fields = text.split(separator: ".", omittingEmptySubsequences: false)
        guard fields.count == 3, fields.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0.isASCII && $0.isNumber } }) else { return nil }
        let numbers = fields.compactMap { Int($0) }
        return numbers.count == 3 ? numbers : nil
    }

    func newer(than current: String) throws -> String? {
        guard !draft, !prerelease else { return nil }
        let version = tag_name.hasPrefix("v") ? String(tag_name.dropFirst()) : tag_name
        guard let old = Self.parts(current), let new = Self.parts(version) else { throw URLError(.cannotParseResponse) }
        return old.lexicographicallyPrecedes(new) ? version : nil
    }

    static func latest() async throws -> Release {
        let url = URL(string:"https://api.github.com/repos/nguyeehub/notch-drawer/releases/latest")!
        var request = URLRequest(url:url, cachePolicy:.reloadIgnoringLocalCacheData, timeoutInterval:20)
        request.setValue("NotchDrawer", forHTTPHeaderField:"User-Agent")
        let session = URLSession(configuration:.ephemeral)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for:request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(Release.self, from:data)
    }
}

struct BrewInstall {
    let prefix: URL
    let formula: Bool
    let destination: URL

    // Match the actual bundle, not just the presence of Homebrew on this Mac.
    static func find(app: URL, version: String, roots: [String] = ["/opt/homebrew", "/usr/local"]) -> Self? {
        let file = FileManager.default
        let actual = app.resolvingSymlinksInPath()
        for root in roots {
            let prefix = URL(fileURLWithPath:root)
            guard file.isExecutableFile(atPath:prefix.appendingPathComponent("bin/brew").path) else { continue }
            let opt = prefix.appendingPathComponent("opt/notch-drawer/libexec/Notch Drawer.app")
            if opt.resolvingSymlinksInPath().path == actual.path {
                return Self(prefix:prefix, formula:true, destination:opt)
            }
            let staged = prefix.appendingPathComponent("Caskroom/notch-drawer/\(version)/notch-drawer-\(version)/build/Notch Drawer.app")
            if (try? file.destinationOfSymbolicLink(atPath:staged.path)) != nil,
               staged.resolvingSymlinksInPath().path == actual.path {
                return Self(prefix:prefix, formula:false, destination:actual)
            }
        }
        return nil
    }

    func upgrade(to version: String) throws {
        // Fixed commands only. Never run commands or download URLs from release metadata.
        for args in [["update"], ["upgrade", formula ? "--formula" : "--cask", "nguyeehub/tap/notch-drawer"]] {
            let task = Process()
            task.executableURL = prefix.appendingPathComponent("bin/brew")
            task.arguments = args
            var env = ProcessInfo.processInfo.environment
            env["PATH"] = prefix.path + "/bin:/usr/bin:/bin:/usr/sbin:/sbin"
            env["HOMEBREW_NO_AUTO_UPDATE"] = "1"
            env["HOMEBREW_NO_INSTALL_CLEANUP"] = "1"
            env["GIT_TERMINAL_PROMPT"] = "0"
            task.environment = env
            task.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
            task.standardInput = FileHandle.nullDevice
            task.standardOutput = FileHandle.nullDevice
            task.standardError = FileHandle.nullDevice
            try task.run()
            task.waitUntilExit()
            guard task.terminationStatus == 0 else { throw CocoaError(.executableLoad) }
        }
        let plist = try Data(contentsOf: destination.appendingPathComponent("Contents/Info.plist"))
        let info = try PropertyListSerialization.propertyList(from:plist, format:nil) as? [String:Any]
        guard info?["CFBundleIdentifier"] as? String == "local.notchshelf.app",
              let installed = info?["CFBundleShortVersionString"] as? String,
              let found = Release.parts(installed), let expected = Release.parts(version),
              !found.lexicographicallyPrecedes(expected),
              FileManager.default.isExecutableFile(atPath:destination.appendingPathComponent("Contents/MacOS/NotchDrawer").path)
        else { throw CocoaError(.fileReadCorruptFile) }
    }
}

@MainActor
final class Updates: ObservableObject {
    static let shared = Updates()
    static let releases = URL(string:"https://github.com/nguyeehub/notch-drawer/releases/latest")!
    private let current = Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "0.0.0"
    private let defaults = UserDefaults.standard
    private var timer: Timer?
    private var checking = false
    private var showResult = false
    @Published private(set) var available: String?
    @Published private(set) var installing = false
    @Published var automatic = !UserDefaults.standard.bool(forKey:"disableUpdateChecks") {
        didSet {
            defaults.set(!automatic, forKey:"disableUpdateChecks")
            schedule()
        }
    }

    func schedule() {
        timer?.invalidate()
        guard automatic else { return }
        let last = defaults.object(forKey:"lastUpdateCheck") as? Date ?? .distantPast
        let delay = min(86400, max(10, last.timeIntervalSinceNow + 86400))
        if let cached = defaults.string(forKey:"latestStableVersion"),
           let version = try? Release(tag_name:cached, draft:false, prerelease:false).newer(than:current) {
            available = version
        }
        let next = Timer(fire:Date().addingTimeInterval(delay), interval:0, repeats:false) { _ in
            Task { @MainActor in self.check(manual:false) }
        }
        next.tolerance = min(300, delay / 10)
        timer = next
        RunLoop.main.add(next, forMode:.common)
    }

    func check(manual: Bool = true) {
        guard !installing, manual || automatic else { return }
        showResult = showResult || manual
        guard !checking else { return }
        checking = true
        defaults.set(Date(), forKey:"lastUpdateCheck")
        schedule()
        Task {
            do {
                let release = try await Release.latest()
                available = try release.newer(than:current)
                defaults.set(available, forKey:"latestStableVersion")
                if showResult { review() }
            } catch {
                if showResult { alert("Couldn’t check for updates", "Try again later or check the release page.", link:true) }
            }
            checking = false
            showResult = false
        }
    }

    private func alert(_ title:String, _ detail:String, link:Bool = false) {
        let panel = NSAlert()
        panel.messageText = title
        panel.informativeText = detail
        panel.addButton(withTitle:"OK")
        if link { panel.addButton(withTitle:"View Releases") }
        NSApp.activate()
        if panel.runModal() == .alertSecondButtonReturn { NSWorkspace.shared.open(Self.releases) }
    }

    func review() {
        guard !installing else { return }
        guard let version = available else {
            alert("You’re up to date", "Notch Drawer \(current) is installed.")
            return
        }
        let brew = BrewInstall.find(app:Bundle.main.bundleURL, version:current)
        let panel = NSAlert()
        panel.messageText = "Notch Drawer \(version) is available"
        panel.informativeText = brew == nil
            ? "You have \(current). Download the new disk image, quit Notch Drawer and replace the app in Applications."
            : "Homebrew will refresh its package lists, build the update and relaunch Notch Drawer. This may take a few minutes. You may need to enable Accessibility again."
        panel.addButton(withTitle:brew == nil ? "View Release" : "Update & Relaunch")
        panel.addButton(withTitle:"Later")
        if brew != nil { panel.addButton(withTitle:"Release Notes") }
        NSApp.activate()
        let result = panel.runModal()
        guard result != .alertSecondButtonReturn else { return }
        guard let brew, result == .alertFirstButtonReturn else {
            NSWorkspace.shared.open(Self.releases)
            return
        }
        installing = true
        Task {
            do {
                try await Task.detached(priority:.utility) { try brew.upgrade(to:version) }.value
                let open = Process()
                open.executableURL = URL(fileURLWithPath:"/usr/bin/open")
                open.arguments = ["-n", brew.destination.path]
                try open.run()
                open.waitUntilExit()
                guard open.terminationStatus == 0 else { throw CocoaError(.executableLoad) }
                installing = false
                NSApp.terminate(nil)
            } catch {
                installing = false
                alert("Couldn’t finish the update", "Homebrew may still be waiting for this release or need your attention. Try again later.", link:true)
            }
        }
    }
}
