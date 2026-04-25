import Foundation

class HIDRemapper {
    static let shared = HIDRemapper()

    // HID usage page 0x07 key codes
    private let capsLockHID: UInt64 = 0x700000039
    private let rightCmdHID: UInt64 = 0x7000000E7
    private let f18HID:      UInt64 = 0x70000006D

    private init() {}

    func applyMappings() {
        let s = Settings.shared
        var mappings: [(src: UInt64, dst: UInt64)] = []

        // Remap physical CapsLock → F18 to eliminate the modifier-key delay.
        // F18 is a plain (non-modifier) key so macOS applies no hold delay.
        // Our CGEventTap then catches F18 and switches the IME directly.
        if s.removeCapsDelay {
            mappings.append((src: capsLockHID, dst: f18HID))
        }

        // Remap physical Right Command → CapsLock so it acts as a real caps key.
        if s.rightCmdToCapsLock {
            mappings.append((src: rightCmdHID, dst: capsLockHID))
        }

        let entries = mappings.map {
            "{\"HIDKeyboardModifierMappingSrc\":\($0.src),\"HIDKeyboardModifierMappingDst\":\($0.dst)}"
        }.joined(separator: ",")

        run(json: "{\"UserKeyMapping\":[\(entries)]}")
    }

    func clearMappings() {
        run(json: "{\"UserKeyMapping\":[]}")
    }

    private func run(json: String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
        p.arguments = ["property", "--set", json]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try? p.run()
        p.waitUntilExit()
    }
}
