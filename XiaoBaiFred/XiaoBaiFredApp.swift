import SwiftUI

@main
struct XiaoBaiFredApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var clipboardMonitor = ClipboardMonitor.shared
    @StateObject private var snippetEngine = SnippetEngine.shared
    @StateObject private var storageManager = StorageManager.shared

    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
                .environmentObject(clipboardMonitor)
                .environmentObject(snippetEngine)
                .environmentObject(storageManager)
        } label: {
            Image(nsImage: AppDelegate.menuBarIcon)
        }
        Settings {
            SettingsView()
                .environmentObject(storageManager)
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    let searchPanel = SearchPanelController.shared
    private var windowObserver: NSObjectProtocol?
    var settingsWindow: NSWindow?

    /// 菜单栏图标，从 Bundle.module 资源加载
    static var menuBarIcon: NSImage {
        if let url = Bundle.module.url(forResource: "MenuBarIcon@2x", withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            img.isTemplate = false
            img.size = NSSize(width: 18, height: 18)
            return img
        }
        return NSImage(systemSymbolName: "command.circle.fill", accessibilityDescription: nil) ?? NSImage()
    }

    /// 应用图标
    static func setupAppIcon() {
        if let url = Bundle.module.url(forResource: "AppIcon", withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            NSApp.applicationIconImage = img
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 隐藏 Dock 图标，确保作为菜单栏应用运行
        NSApp.setActivationPolicy(.accessory)

        // 设置应用图标
        AppDelegate.setupAppIcon()

        StorageManager.shared.setup()
        ClipboardMonitor.shared.start()
        SnippetEngine.shared.start()
        HotkeyManager.shared.register()
        PermissionsManager.shared.checkAndRequest()

        // 设置窗口关闭后恢复 accessory 模式
        windowObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: nil,
            queue: .main
        ) { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                // 没有可见窗口时恢复 accessory
                let hasVisibleWindow = NSApp.windows.contains { $0.isVisible && $0.className.contains("Settings") }
                if !hasVisibleWindow {
                    NSApp.setActivationPolicy(.accessory)
                }
            }
        }
    }
}

struct MenuBarView: View {
    @EnvironmentObject var clipboardMonitor: ClipboardMonitor

    var body: some View {
        Button("Search (⌥Space)") {
            SearchPanelController.shared.toggle()
        }
        .keyboardShortcut(" ", modifiers: .option)

        Divider()

        Button("Clipboard History (⌥⇧V)") {
            SearchPanelController.shared.show(tab: .clipboard)
        }
        Button("Snippets") {
            SearchPanelController.shared.show(tab: .snippets)
        }
        Button("Workflows") {
            SearchPanelController.shared.show(tab: .workflows)
        }

        Divider()

        Button("Settings...") {
            let delegate = NSApp.delegate as? AppDelegate
            if let window = delegate?.settingsWindow, window.isVisible {
                window.makeKeyAndOrderFront(nil)
                NSApp.activate(ignoringOtherApps: true)
                return
            }
            let settingsView = SettingsView()
                .environmentObject(StorageManager.shared)
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 450, height: 350),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.title = "小白fred Settings"
            window.contentView = NSHostingView(rootView: settingsView)
            window.center()
            window.isReleasedWhenClosed = false
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            delegate?.settingsWindow = window
        }
        .keyboardShortcut(",", modifiers: .command)

        Button("Quit 小白fred") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q", modifiers: .command)
    }
}
