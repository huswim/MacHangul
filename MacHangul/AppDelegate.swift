import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    private let menuBar = MenuBarController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        menuBar.setup()
        requestAccessibility()
    }

    func applicationWillTerminate(_ notification: Notification) {
        KeyboardEventTap.shared.stop()
        HIDRemapper.shared.clearMappings()
    }

    private func requestAccessibility() {
        if AXIsProcessTrusted() {
            activate()
            return
        }
        // Prompt the user to grant access; poll until granted.
        let opts = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(opts)

        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            if AXIsProcessTrusted() {
                timer.invalidate()
                self?.activate()
            }
        }
    }

    private func activate() {
        HIDRemapper.shared.applyMappings()
        KeyboardEventTap.shared.start()
    }
}
