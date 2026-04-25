import Cocoa
import ServiceManagement

class MenuBarController {
    private var statusItem: NSStatusItem!

    private var wonItem: NSMenuItem!
    private var capsDelayItem: NSMenuItem!
    private var rightCmdItem: NSMenuItem!
    private var loginItem: NSMenuItem!

    func setup() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let btn = statusItem.button {
            btn.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "MacHangul")
            btn.image?.isTemplate = true
        }
        statusItem.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        let s = Settings.shared

        wonItem = item("₩ → `", on: s.wonToBacktick, action: #selector(toggleWon))
        menu.addItem(wonItem)

        capsDelayItem = item("Remove Caps Lock Delay (한/영)", on: s.removeCapsDelay, action: #selector(toggleCapsDelay))
        menu.addItem(capsDelayItem)

        rightCmdItem = item("Right ⌘ → Caps Lock", on: s.rightCmdToCapsLock, action: #selector(toggleRightCmd))
        menu.addItem(rightCmdItem)

        menu.addItem(.separator())

        loginItem = item("Launch at Login", on: s.launchAtLogin, action: #selector(toggleLogin))
        menu.addItem(loginItem)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "Quit MacHangul", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)

        return menu
    }

    private func item(_ title: String, on: Bool, action: Selector) -> NSMenuItem {
        let it = NSMenuItem(title: title, action: action, keyEquivalent: "")
        it.target = self
        it.state = on ? .on : .off
        return it
    }

    @objc private func toggleWon() {
        Settings.shared.wonToBacktick.toggle()
        wonItem.state = Settings.shared.wonToBacktick ? .on : .off
    }

    @objc private func toggleCapsDelay() {
        Settings.shared.removeCapsDelay.toggle()
        capsDelayItem.state = Settings.shared.removeCapsDelay ? .on : .off
        HIDRemapper.shared.applyMappings()
    }

    @objc private func toggleRightCmd() {
        Settings.shared.rightCmdToCapsLock.toggle()
        rightCmdItem.state = Settings.shared.rightCmdToCapsLock ? .on : .off
        HIDRemapper.shared.applyMappings()
    }

    @objc private func toggleLogin() {
        Settings.shared.launchAtLogin.toggle()
        loginItem.state = Settings.shared.launchAtLogin ? .on : .off
        applyLoginItem(Settings.shared.launchAtLogin)
    }

    private func applyLoginItem(_ enable: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enable { try SMAppService.mainApp.register() }
                else       { try SMAppService.mainApp.unregister() }
            } catch {
                NSLog("MacHangul: login item error: \(error)")
            }
        }
    }
}
