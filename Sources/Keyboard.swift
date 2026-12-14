import Cocoa
import Carbon.HIToolbox

struct KeyboardSource: Identifiable {
    let id: String
    let name: String
    let selected: Bool
    private let source: TISInputSource

    static func enabled() -> [Self] {
        let filter: [String:Any] = [
            kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String,
            kTISPropertyInputSourceIsSelectCapable as String: true
        ]
        guard let list = TISCreateInputSourceList(filter as CFDictionary, false)?.takeRetainedValue() as? [TISInputSource] else { return [] }
        return list.compactMap { input in
            func property(_ key: CFString) -> AnyObject? {
                guard let value = TISGetInputSourceProperty(input, key) else { return nil }
                return Unmanaged<AnyObject>.fromOpaque(value).takeUnretainedValue()
            }
            guard let id = property(kTISPropertyInputSourceID) as? String,
                  let name = property(kTISPropertyLocalizedName) as? String else { return nil }
            return Self(id:id, name:name, selected:property(kTISPropertyInputSourceIsSelected) as? Bool == true, source:input)
        }
    }

    func select() -> Bool { TISSelectInputSource(source) == noErr }
}
