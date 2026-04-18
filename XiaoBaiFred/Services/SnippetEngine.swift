import AppKit
import Carbon.HIToolbox

final class SnippetEngine: ObservableObject {
    static let shared = SnippetEngine()

    @Published var snippets: [Snippet] = []

    fileprivate var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var keyBuffer: String = ""
    private let maxBufferLength = 100

    private init() {}

    func start() {
        guard AXIsProcessTrusted() else {
            print("SnippetEngine: Accessibility permissions not granted")
            return
        }

        refreshSnippets()
        installEventTap()
    }

    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }

    func refreshSnippets() {
        snippets = StorageManager.shared.fetchAllSnippets().filter { $0.isEnabled }
    }

    private func installEventTap() {
        let eventMask: CGEventMask = (1 << CGEventType.keyDown.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: eventMask,
            callback: snippetEventCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            print("Failed to create event tap")
            return
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    fileprivate func handleKeyEvent(_ keyCode: Int64, _ chars: String) {
        keyBuffer += chars
        if keyBuffer.count > maxBufferLength {
            keyBuffer = String(keyBuffer.suffix(maxBufferLength))
        }

        for snippet in snippets {
            if keyBuffer.hasSuffix(snippet.keyword) {
                deleteKeyword(keyword: snippet.keyword)
                let expanded = PlaceholderParser.parse(snippet.expansion)
                typeText(expanded)
                keyBuffer = ""
                return
            }
        }
    }

    private func deleteKeyword(keyword: String) {
        let source = CGEventSource(stateID: .hidSystemState)
        for _ in keyword {
            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0x33, keyDown: true) // Delete
            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0x33, keyDown: false)
            keyDown?.post(tap: .cghidEventTap)
            keyUp?.post(tap: .cghidEventTap)
            usleep(10000)
        }
    }

    private func typeText(_ text: String) {
        let source = CGEventSource(stateID: .hidSystemState)
        for char in text.unicodeScalars {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true) else { continue }
            var unicodeChar = UniChar(char.value)
            event.keyboardSetUnicodeString(stringLength: 1, unicodeString: &unicodeChar)
            event.post(tap: .cghidEventTap)

            guard let upEvent = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false) else { continue }
            var unicodeCharUp = UniChar(char.value)
            upEvent.keyboardSetUnicodeString(stringLength: 1, unicodeString: &unicodeCharUp)
            upEvent.post(tap: .cghidEventTap)
        }
    }
}

private func snippetEventCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    // 当系统因超时禁用 event tap 时，重新启用
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let userInfo = userInfo {
            let engine = Unmanaged<SnippetEngine>.fromOpaque(userInfo).takeUnretainedValue()
            if let tap = engine.eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
        }
        return Unmanaged.passRetained(event)
    }

    guard type == .keyDown else {
        return Unmanaged.passRetained(event)
    }

    guard let userInfo = userInfo else {
        return Unmanaged.passRetained(event)
    }

    let engine = Unmanaged<SnippetEngine>.fromOpaque(userInfo).takeUnretainedValue()
    let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
    let chars = event.copy()?.keyboardString() ?? ""

    engine.handleKeyEvent(keyCode, chars)

    return Unmanaged.passRetained(event)
}

extension CGEvent {
    func keyboardString() -> String {
        var length = 0
        self.keyboardGetUnicodeString(maxStringLength: 0, actualStringLength: &length, unicodeString: nil)
        var chars = [UniChar](repeating: 0, count: length)
        self.keyboardGetUnicodeString(maxStringLength: length, actualStringLength: &length, unicodeString: &chars)
        return String(utf16CodeUnits: chars, count: length)
    }
}
