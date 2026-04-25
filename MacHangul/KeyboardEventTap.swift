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
        guard type == .keyDown else { return Unmanaged.passRetained(event) }

        let keyCode = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
        let s = Settings.shared

        // Feature 2: F18 (remapped from CapsLock) → switch IME immediately, no delay.
        if keyCode == f18KeyCode && s.removeCapsDelay {
            InputSourceManager.shared.switchInputSource()
            return nil
        }

        // Feature 1: ₩ key while Korean IME is active → force output to backtick.
        if keyCode == graveKeyCode && s.wonToBacktick && InputSourceManager.shared.isKoreanActive() {
            var backtick: UniChar = 0x60
            event.keyboardSetUnicodeString(stringLength: 1, unicodeString: &backtick)
            return Unmanaged.passRetained(event)
        }

        return Unmanaged.passRetained(event)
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
