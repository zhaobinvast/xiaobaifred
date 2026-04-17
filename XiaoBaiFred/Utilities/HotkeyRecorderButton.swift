import SwiftUI
import AppKit

/// 快捷键录制按钮
struct HotkeyRecorderButton: NSViewRepresentable {
    let label: String
    @Binding var keyCode: UInt16
    @Binding var modifiers: UInt32

    func makeNSView(context: Context) -> HotkeyRecorderView {
        let view = HotkeyRecorderView()
        view.label = label
        view.keyCode = keyCode
        view.modifiers = modifiers
        view.onChange = { code, mods in
            keyCode = code
            modifiers = mods
        }
        return view
    }

    func updateNSView(_ nsView: HotkeyRecorderView, context: Context) {
        nsView.keyCode = keyCode
        nsView.modifiers = modifiers
        nsView.updateDisplay()
    }
}

class HotkeyRecorderView: NSView {
    var label = ""
    var keyCode: UInt16 = 0
    var modifiers: UInt32 = 0
    var onChange: ((UInt16, UInt32) -> Void)?

    private var isRecording = false
    private var monitor: Any?
    private let button = NSButton()

    override init(frame: NSRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        button.bezelStyle = .rounded
        button.target = self
        button.action = #selector(clicked)
        button.translatesAutoresizingMaskIntoConstraints = false
        addSubview(button)
        NSLayoutConstraint.activate([
            button.leadingAnchor.constraint(equalTo: leadingAnchor),
            button.trailingAnchor.constraint(equalTo: trailingAnchor),
            button.topAnchor.constraint(equalTo: topAnchor),
            button.bottomAnchor.constraint(equalTo: bottomAnchor),
            button.widthAnchor.constraint(greaterThanOrEqualToConstant: 140),
            button.heightAnchor.constraint(equalToConstant: 24)
        ])
        updateDisplay()
    }

    func updateDisplay() {
        if isRecording {
            button.title = "按下快捷键..."
        } else {
            button.title = hotkeyString()
        }
    }

    @objc private func clicked() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    private func startRecording() {
        isRecording = true
        updateDisplay()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKey(event)
            return nil
        }
    }

    private func stopRecording() {
        isRecording = false
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        updateDisplay()
    }

    private func handleKey(_ event: NSEvent) {
        let mods = event.modifierFlags

        // 至少需要一个修饰键
        guard mods.contains(.option) || mods.contains(.command) || mods.contains(.control) else {
            return
        }

        // Escape 取消
        if event.keyCode == 53 {
            stopRecording()
            return
        }

        var rawMods: UInt32 = 0
        if mods.contains(.control) { rawMods |= 0x040000 }
        if mods.contains(.option)  { rawMods |= 0x080000 }
        if mods.contains(.shift)   { rawMods |= 0x020000 }
        if mods.contains(.command) { rawMods |= 0x100000 }

        keyCode = event.keyCode
        modifiers = rawMods
        onChange?(keyCode, modifiers)
        stopRecording()
    }

    private func hotkeyString() -> String {
        var result = ""
        if modifiers & 0x040000 != 0 { result += "⌃" }
        if modifiers & 0x080000 != 0 { result += "⌥" }
        if modifiers & 0x020000 != 0 { result += "⇧" }
        if modifiers & 0x100000 != 0 { result += "⌘" }
        result += keyName(keyCode)
        return result
    }

    private func keyName(_ code: UInt16) -> String {
        switch code {
        case 49: return "Space"
        case 36: return "Return"
        case 48: return "Tab"
        case 51: return "Delete"
        case 0: return "A"; case 11: return "B"; case 8: return "C"
        case 2: return "D"; case 14: return "E"; case 3: return "F"
        case 5: return "G"; case 4: return "H"; case 34: return "I"
        case 38: return "J"; case 40: return "K"; case 37: return "L"
        case 46: return "M"; case 45: return "N"; case 31: return "O"
        case 35: return "P"; case 12: return "Q"; case 15: return "R"
        case 1: return "S"; case 17: return "T"; case 32: return "U"
        case 9: return "V"; case 7: return "W"; case 16: return "X"
        case 6: return "Y"; case 13: return "Z"
        case 18: return "1"; case 19: return "2"; case 20: return "3"
        case 21: return "4"; case 23: return "5"; case 22: return "6"
        case 26: return "7"; case 28: return "8"; case 25: return "9"
        case 29: return "0"
        default: return "Key\(code)"
        }
    }
}
