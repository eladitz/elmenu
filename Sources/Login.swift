// Opening at login: offered once, and it says so when macOS refuses.

import AppKit
import ServiceManagement

@MainActor
enum LoginItem {
    static var isOn: Bool { SMAppService.mainApp.status == .enabled }

    /// Switches it on or off; on failure explains and points to System Settings, where macOS has the last word.
    static func set(_ on: Bool) {
        var reason = ""
        do { try on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister() }
        catch { reason = error.localizedDescription }
        guard isOn != on else { return }
        DispatchQueue.main.async { explain(on: on, reason: reason) }   // after the menu or switch that asked has finished
    }

    private static func explain(on: Bool, reason: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = on ? "macOS didn't let Elmenu open at login" : "macOS didn't stop Elmenu opening at login"
        alert.informativeText = "You can change it in System Settings ▸ General ▸ Login Items." + (reason.isEmpty ? "" : "\n\n\(reason)")
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn { SMAppService.openSystemSettingsLoginItems() }
    }

    /// Asks the first time Elmenu is up and running. Not while it's run from the disk image or Downloads:
    /// macOS would remember that place.
    static func offerOnce() {
        let key = "offeredLoginItem"
        guard !UserDefaults.standard.bool(forKey: key), Bundle.main.bundlePath.contains("/Applications/") else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            guard !UserDefaults.standard.bool(forKey: key) else { return }
            UserDefaults.standard.set(true, forKey: key)
            guard !isOn else { return }
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "Open Elmenu when you log in?"
            alert.informativeText = "It waits in the menu bar so your windows always have their menus. You can change this later from the menu bar icon."
            alert.addButton(withTitle: "Open at Login")
            alert.addButton(withTitle: "Not Now")
            if alert.runModal() == .alertFirstButtonReturn { set(true) }
        }
    }

    /// Development aid: `--open-at-login on|off|status` changes it, prints the result and quits.
    static func runCommand() {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--open-at-login"), i + 1 < args.count else { return }
        do {
            if args[i + 1] == "on" { try SMAppService.mainApp.register() }
            if args[i + 1] == "off" { try SMAppService.mainApp.unregister() }
        } catch { print("macOS refused:", error.localizedDescription) }
        print("open at login:", isOn ? "on" : "off", "(status \(SMAppService.mainApp.status.rawValue))")
        exit(0)
    }
}
