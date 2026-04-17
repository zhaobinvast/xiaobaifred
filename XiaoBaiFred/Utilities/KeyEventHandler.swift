import SwiftUI
import AppKit

/// NSView-based key event handler compatible with macOS 13+
struct KeyEventHandler: NSViewRepresentable {
    let onReturn: () -> Void
    let onUp: () -> Void
    let onDown: () -> Void

    func makeNSView(context: Context) -> KeyCaptureView {
        let view = KeyCaptureView()
        view.onReturn = onReturn
        view.onUp = onUp
        view.onDown = onDown
        return view
    }

    func updateNSView(_ nsView: KeyCaptureView, context: Context) {
        nsView.onReturn = onReturn
        nsView.onUp = onUp
        nsView.onDown = onDown
    }
}

class KeyCaptureView: NSView {
    var onReturn: (() -> Void)?
    var onUp: (() -> Void)?
    var onDown: (() -> Void)?

    private var monitor: Any?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil && monitor == nil {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self = self else { return event }
                switch event.keyCode {
                case 36: // Return
                    self.onReturn?()
                    return nil
                case 126: // Up
                    self.onUp?()
                    return nil
                case 125: // Down
                    self.onDown?()
                    return nil
                default:
                    return event
                }
            }
        }
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil, let monitor = monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }
}
