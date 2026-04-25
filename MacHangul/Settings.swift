import Foundation

class Settings {
    static let shared = Settings()

    private let defaults = UserDefaults.standard

    var wonToBacktick: Bool {
        get { defaults.bool(forKey: "wonToBacktick") }
        set { defaults.set(newValue, forKey: "wonToBacktick") }
    }

    var removeCapsDelay: Bool {
        get { defaults.bool(forKey: "removeCapsDelay") }
        set { defaults.set(newValue, forKey: "removeCapsDelay") }
    }

    var rightCmdToCapsLock: Bool {
        get { defaults.bool(forKey: "rightCmdToCapsLock") }
        set { defaults.set(newValue, forKey: "rightCmdToCapsLock") }
    }

    var launchAtLogin: Bool {
        get { defaults.bool(forKey: "launchAtLogin") }
        set { defaults.set(newValue, forKey: "launchAtLogin") }
    }

    private init() {
        if !defaults.bool(forKey: "hasLaunched") {
            defaults.set(true, forKey: "wonToBacktick")
            defaults.set(true, forKey: "removeCapsDelay")
            defaults.set(true, forKey: "rightCmdToCapsLock")
            defaults.set(false, forKey: "launchAtLogin")
            defaults.set(true, forKey: "hasLaunched")
        }
    }
}
