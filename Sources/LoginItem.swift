import Cocoa
import ServiceManagement

enum LoginItem {
    private static let configured = "loginItemConfigured"
    private static var service: SMAppService { .mainApp }
    static var enabled: Bool { service.status == .enabled }

    static func shouldRegister(url: URL, configured: Bool, status: SMAppService.Status) -> Bool {
        let folder = url.deletingLastPathComponent().standardizedFileURL.path
        let installed = folder == "/Applications" ||
            folder == FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications").path
        return installed && !configured && (status == .notRegistered || status == .notFound)
    }

    static func configureOnce() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: configured) else { return }
        let state = service.status
        if state == .enabled || state == .requiresApproval {
            defaults.set(true, forKey: configured)
        } else if shouldRegister(url: Bundle.main.bundleURL, configured: false, status: state) {
            setEnabled(true)
        }
    }

    static func setEnabled(_ value: Bool) {
        // Never undo a later opt-out in System Settings on a subsequent launch.
        UserDefaults.standard.set(true, forKey: configured)
        do {
            if value {
                if service.status == .requiresApproval {
                    SMAppService.openSystemSettingsLoginItems()
                    return
                }
                if !enabled { try service.register() }
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            } else if enabled {
                try service.unregister()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.messageText = "Couldn’t change Open at Login"
            alert.addButton(withTitle: "Login Items…")
            alert.addButton(withTitle: "Cancel")
            if alert.runModal() == .alertFirstButtonReturn { SMAppService.openSystemSettingsLoginItems() }
        }
    }

    static func isLoginLaunch(_ event: NSAppleEventDescriptor?) -> Bool {
        guard let event, event.eventID == kAEOpenApplication else { return false }
        return event.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == keyAELaunchedAsLogInItem
            || event.paramDescriptor(forKeyword: AEKeyword(keyAELaunchedAsLogInItem)) != nil
    }
}
