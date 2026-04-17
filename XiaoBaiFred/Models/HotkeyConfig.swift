import Foundation

struct HotkeyConfig: Codable {
    var searchKeyCode: UInt16
    var searchModifiers: UInt32
    var clipboardKeyCode: UInt16
    var clipboardModifiers: UInt32

    static let `default` = HotkeyConfig(
        searchKeyCode: 49,      // Space
        searchModifiers: 0x080000,  // Option
        clipboardKeyCode: 9,    // V
        clipboardModifiers: 0x0A0000   // Option + Shift
    )

    var searchDescription: String {
        modifierString(searchModifiers) + keyString(searchKeyCode)
    }

    var clipboardDescription: String {
        modifierString(clipboardModifiers) + keyString(clipboardKeyCode)
    }

    private func modifierString(_ mods: UInt32) -> String {
        var result = ""
        if mods & 0x100000 != 0 { result += "⌃" }  // Control
        if mods & 0x080000 != 0 { result += "⌥" }  // Option
        if mods & 0x020000 != 0 { result += "⇧" }  // Shift
        if mods & 0x100000 != 0 { result += "⌘" }  // Command
        return result
    }

    private func keyString(_ code: UInt16) -> String {
        switch code {
        case 49: return "Space"
        case 36: return "Return"
        case 9: return "V"
        case 0: return "A"
        case 11: return "B"
        case 8: return "C"
        case 2: return "D"
        case 14: return "E"
        case 3: return "F"
        case 5: return "G"
        case 4: return "H"
        case 34: return "I"
        case 38: return "J"
        case 40: return "K"
        case 37: return "L"
        case 46: return "M"
        case 45: return "N"
        case 31: return "O"
        case 35: return "P"
        case 12: return "Q"
        case 15: return "R"
        case 1: return "S"
        case 17: return "T"
        case 32: return "U"
        case 7: return "W"
        case 16: return "X"
        case 6: return "Y"
        case 13: return "Z"
        default: return "Key\(code)"
        }
    }
}

final class HotkeyPreferences {
    static let shared = HotkeyPreferences()

    private let key = "com.xiaobaifred.hotkeyConfig"

    private init() {}

    func load() -> HotkeyConfig {
        guard let data = UserDefaults.standard.data(forKey: key),
              let config = try? JSONDecoder().decode(HotkeyConfig.self, from: data) else {
            return .default
        }
        return config
    }

    func save(_ config: HotkeyConfig) {
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
