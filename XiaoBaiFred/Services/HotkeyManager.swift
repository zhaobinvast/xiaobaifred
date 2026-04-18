import AppKit
import Carbon.HIToolbox

final class HotkeyManager {
    static let shared = HotkeyManager()

    fileprivate var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private(set) var config: HotkeyConfig

    private init() {
        config = HotkeyPreferences.shared.load()
    }

    func register() {
        // 先移除旧的 tap
        unregister()

        let eventMask: CGEventMask = (1 << CGEventType.keyDown.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: eventMask,
            callback: hotkeyCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            print("HotkeyManager: Failed to create event tap.")
            return
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func updateConfig(_ newConfig: HotkeyConfig) {
        config = newConfig
        HotkeyPreferences.shared.save(newConfig)
    }

    private func unregister() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }

    fileprivate func matchesSearch(keyCode: Int64, flags: CGEventFlags) -> Bool {
        return keyCode == Int64(config.searchKeyCode) && matchModifiers(flags, config.searchModifiers)
    }

    fileprivate func matchesClipboard(keyCode: Int64, flags: CGEventFlags) -> Bool {
        return keyCode == Int64(config.clipboardKeyCode) && matchModifiers(flags, config.clipboardModifiers)
    }

    private func matchModifiers(_ flags: CGEventFlags, _ expected: UInt32) -> Bool {
        let hasOption = flags.contains(.maskAlternate)
        let hasShift = flags.contains(.maskShift)
        let hasCommand = flags.contains(.maskCommand)
        let hasControl = flags.contains(.maskControl)

        let expectOption = expected & 0x080000 != 0
        let expectShift = expected & 0x020000 != 0
        let expectCommand = expected & 0x100000 != 0
        let expectControl = expected & 0x040000 != 0

        return hasOption == expectOption && hasShift == expectShift
            && hasCommand == expectCommand && hasControl == expectControl
    }
}

private func hotkeyCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    // 当系统因超时禁用 event tap 时，重新启用
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let userInfo = userInfo {
            let manager = Unmanaged<HotkeyManager>.fromOpaque(userInfo).takeUnretainedValue()
            if let tap = manager.eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
        }
        return Unmanaged.passRetained(event)
    }

    guard type == .keyDown, let userInfo = userInfo else {
        return Unmanaged.passRetained(event)
    }

    let manager = Unmanaged<HotkeyManager>.fromOpaque(userInfo).takeUnretainedValue()
    let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
    let flags = event.flags

    if manager.matchesSearch(keyCode: keyCode, flags: flags) {
        DispatchQueue.main.async {
            SearchPanelController.shared.toggle()
        }
        return Unmanaged.passRetained(event)
    }

    if manager.matchesClipboard(keyCode: keyCode, flags: flags) {
        DispatchQueue.main.async {
            ClipboardPanelController.shared.toggle()
        }
        return Unmanaged.passRetained(event)
    }

    return Unmanaged.passRetained(event)
}
