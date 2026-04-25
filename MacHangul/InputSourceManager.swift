import Carbon.HIToolbox
import Foundation

class InputSourceManager {
    static let shared = InputSourceManager()

    private init() {}

    func isKoreanActive() -> Bool {
        guard let srcRef = TISCopyCurrentKeyboardInputSource() else { return false }
        let source = srcRef.takeRetainedValue()
        guard let langPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceLanguages) else { return false }
        let langs = Unmanaged<CFArray>.fromOpaque(langPtr).takeUnretainedValue() as [AnyObject]
        return (langs.first as? String) == "ko"
    }

    func switchInputSource() {
        let isKorean = isKoreanActive()
        let targetLang = isKorean ? "en" : "ko"

        let filter = [kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String]
        guard let listRef = TISCreateInputSourceList(filter as CFDictionary, false) else { return }
        let list = listRef.takeRetainedValue()
        let count = CFArrayGetCount(list)

        for i in 0..<count {
            guard let ptr = CFArrayGetValueAtIndex(list, i) else { continue }
            let source = Unmanaged<TISInputSource>.fromOpaque(ptr).takeUnretainedValue()

            if let ep = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsEnabled) {
                guard CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(ep).takeUnretainedValue()) else { continue }
            }
            if let sp = TISGetInputSourceProperty(source, kTISPropertyInputSourceIsSelectCapable) {
                guard CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(sp).takeUnretainedValue()) else { continue }
            }

            guard let langPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceLanguages) else { continue }
            let langs = Unmanaged<CFArray>.fromOpaque(langPtr).takeUnretainedValue() as [AnyObject]
            guard let lang = langs.first as? String, lang == targetLang else { continue }

            TISSelectInputSource(source)
            return
        }
    }
}
