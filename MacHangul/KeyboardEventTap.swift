import Carbon
import Cocoa

class KeyboardEventTap {
    static let shared = KeyboardEventTap()

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    // After hidutil remaps physical CapsLock → F18, keyDown events arrive with this keyCode.
    private let f18KeyCode: CGKeyCode = 79
    // Grave/backtick key — Korean layout maps this to ₩.
    private let graveKeyCode: CGKeyCode = 50

    // Marks synthetic grave events we inject so the tap doesn't re-intercept them.
    private static let syntheticMarker: Int64 = 0x4D484255 // 'MHBU'

    // Set when we switched to English to commit composition; cleared on synthetic keyUp.
    private var pendingRestoreToKorean = false

    private init() {}

    func start() {
        let mask: CGEventMask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: eventTapCallback,
            userInfo: selfPtr
        ) else {
            NSLog("MacHangul: CGEventTapCreate failed — grant Accessibility permission.")
            return
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stop() {
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let src = runLoopSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), src, .commonModes) }
        eventTap = nil
        runLoopSource = nil
    }

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let keyCode = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
        let s = Settings.shared

        // Feature 2: F18 (remapped from CapsLock) → switch IME immediately, no delay.
        if type == .keyDown && keyCode == f18KeyCode && s.removeCapsDelay {
            pendingRestoreToKorean = false
            InputSourceManager.shared.switchInputSource()
            return nil
        }

        // Feature 1: ₩ key while Korean IME is active → force output to backtick.
        if keyCode == graveKeyCode && s.wonToBacktick {
            let marker = event.getIntegerValueField(.eventSourceUserData)

            if marker == Self.syntheticMarker {
                // This is our injected event. On keyUp, restore the input source to Korean.
                if type == .keyUp && pendingRestoreToKorean {
                    pendingRestoreToKorean = false
                    if !InputSourceManager.shared.isKoreanActive() {
                        InputSourceManager.shared.switchInputSource()
                    }
                }
                return Unmanaged.passRetained(event)
            }

            if type == .keyDown && InputSourceManager.shared.isKoreanActive() {
                // Switch to English first. This commits any in-progress Korean composition
                // before we inject the backtick, because keyboardSetUnicodeString is ignored
                // by the Korean IME when a character is mid-composition.
                pendingRestoreToKorean = true
                InputSourceManager.shared.switchInputSource()
                // Post a synthetic grave event. Now in English mode, the system outputs `
                // instead of ₩. The keyUp handler above restores Korean when it arrives.
                DispatchQueue.main.async { Self.postSyntheticGrave() }
                return nil
            }
        }

        return Unmanaged.passRetained(event)
    }

    private static func postSyntheticGrave() {
        guard let src = CGEventSource(stateID: .hidSystemState) else { return }
        for isDown in [true, false] {
            guard let ev = CGEvent(keyboardEventSource: src, virtualKey: 50, keyDown: isDown) else { continue }
            ev.setIntegerValueField(.eventSourceUserData, value: syntheticMarker)
            ev.post(tap: .cgSessionEventTap)
        }
    }
}

private func eventTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo else { return Unmanaged.passRetained(event) }
    let tap = Unmanaged<KeyboardEventTap>.fromOpaque(userInfo).takeUnretainedValue()
    return tap.handle(type: type, event: event)
}
