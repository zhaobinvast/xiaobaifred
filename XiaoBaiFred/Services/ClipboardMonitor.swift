import AppKit
import Combine

final class ClipboardMonitor: ObservableObject {
    static let shared = ClipboardMonitor()

    @Published var history: [ClipboardItem] = []

    private var timer: Timer?
    private var lastChangeCount: Int = 0

    private init() {}

    func start() {
        lastChangeCount = NSPasteboard.general.changeCount
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
        refreshHistory()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func checkClipboard() {
        let pasteboard = NSPasteboard.general
        let currentCount = pasteboard.changeCount

        guard currentCount != lastChangeCount else { return }
        lastChangeCount = currentCount

        let item = createClipboardItem(from: pasteboard)
        if item != nil {
            StorageManager.shared.saveClipboardItem(item!)
            refreshHistory()
        }
    }

    private func createClipboardItem(from pasteboard: NSPasteboard) -> ClipboardItem? {
        let frontApp = NSWorkspace.shared.frontmostApplication?.localizedName

        // Image
        if let imageData = pasteboard.data(forType: .png) {
            return ClipboardItem(
                contentType: .image,
                textContent: nil,
                imageData: imageData,
                filePath: nil,
                appSource: frontApp,
                createdAt: Date()
            )
        }

        // Text
        if let text = pasteboard.string(forType: .string), !text.isEmpty {
            return ClipboardItem(
                contentType: .text,
                textContent: text,
                imageData: nil,
                filePath: nil,
                appSource: frontApp,
                createdAt: Date()
            )
        }

        // File
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL],
           let firstURL = urls.first {
            return ClipboardItem(
                contentType: .file,
                textContent: nil,
                imageData: nil,
                filePath: firstURL.path,
                appSource: frontApp,
                createdAt: Date()
            )
        }

        return nil
    }

    func refreshHistory() {
        DispatchQueue.main.async {
            self.history = StorageManager.shared.fetchClipboardHistory()
        }
    }

    func paste(item: ClipboardItem) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        switch item.contentType {
        case .text:
            if let text = item.textContent {
                pasteboard.setString(text, forType: .string)
            }
        case .image:
            if let data = item.imageData {
                pasteboard.setData(data, forType: .png)
            }
        case .file:
            if let path = item.filePath, let url = URL(fileURLWithPath: path) as NSURL? {
                pasteboard.writeObjects([url])
            }
        }

        simulatePaste()
    }

    private func simulatePaste() {
        let source = CGEventSource(stateID: .hidSystemState)

        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true) // V
        keyDown?.flags = .maskCommand

        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false) // V
        keyUp?.flags = .maskCommand

        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }
}
