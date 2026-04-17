import AppKit
import SwiftUI

final class ClipboardPanelController {
    static let shared = ClipboardPanelController()

    private var panel: NSPanel?
    private var hostingView: NSHostingView<ClipboardPanelContent>?
    var previousApp: NSRunningApplication?

    private init() {}

    func toggle() {
        if let panel = panel, panel.isVisible {
            hide()
        } else {
            show()
        }
    }

    func show() {
        previousApp = NSWorkspace.shared.frontmostApplication

        if panel == nil {
            createPanel()
        }

        guard let panel = panel else { return }

        let content = ClipboardPanelContent(onDismiss: { [weak self] in
            self?.hide()
        })
        hostingView = NSHostingView(rootView: content)
        panel.contentView = hostingView

        panel.center()
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func hide() {
        panel?.orderOut(nil)
        previousApp?.activate()
    }

    private func createPanel() {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 400),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.titlebarAppearsTransparent = true
        panel.titleVisibility = .hidden
        panel.isMovableByWindowBackground = true
        panel.backgroundColor = .clear
        panel.hidesOnDeactivate = true
        panel.isReleasedWhenClosed = false

        self.panel = panel
    }
}

struct ClipboardPanelContent: View {
    let onDismiss: () -> Void
    @StateObject private var monitor = ClipboardMonitor.shared
    @State private var selectedIndex: Int = 0

    var filteredItems: [ClipboardItem] {
        var seen = Set<String>()
        var result: [ClipboardItem] = []
        for item in monitor.history {
            let key: String
            switch item.contentType {
            case .text: key = "t:" + (item.textContent ?? "")
            case .file: key = "f:" + (item.filePath ?? "")
            case .image: key = "i:" + (item.imageData.map { String($0.hashValue) } ?? "")
            }
            if !seen.contains(key) {
                seen.insert(key)
                result.append(item)
            }
        }
        return result
    }

    var body: some View {
        VStack(spacing: 0) {
            if filteredItems.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "doc.on.clipboard")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("剪贴板历史为空")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(filteredItems.enumerated()), id: \.element.id) { index, item in
                                ClipboardItemRow(item: item, isSelected: index == selectedIndex)
                                    .id(index)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        selectedIndex = index
                                        pasteAndDismiss(item)
                                    }
                            }
                        }
                    }
                    .background(
                        KeyEventHandler(
                            onReturn: {
                                guard selectedIndex < filteredItems.count else { return }
                                pasteAndDismiss(filteredItems[selectedIndex])
                            },
                            onUp: {
                                if selectedIndex > 0 {
                                    selectedIndex -= 1
                                    proxy.scrollTo(selectedIndex, anchor: .center)
                                }
                            },
                            onDown: {
                                if selectedIndex < filteredItems.count - 1 {
                                    selectedIndex += 1
                                    proxy.scrollTo(selectedIndex, anchor: .center)
                                }
                            }
                        )
                    )
                }
                .onAppear {
                    selectedIndex = 0
                }
            }
        }
        .frame(width: 500, height: 400)
        .background(.ultraThinMaterial)
    }

    private func pasteAndDismiss(_ item: ClipboardItem) {
        onDismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            monitor.paste(item: item)
        }
    }
}
