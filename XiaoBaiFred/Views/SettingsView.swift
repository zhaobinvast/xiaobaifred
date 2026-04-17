import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var storageManager: StorageManager
    @State private var isAccessibilityGranted = false

    var body: some View {
        TabView {
            GeneralSettingsView(isAccessibilityGranted: $isAccessibilityGranted)
                .tabItem {
                    Label("General", systemImage: "gear")
                }

            SnippetSettingsView()
                .tabItem {
                    Label("Snippets", systemImage: "text.snippet")
                }

            AboutView()
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 300)
        .onAppear {
            isAccessibilityGranted = PermissionsManager.shared.isAccessibilityGranted()
        }
    }
}

struct GeneralSettingsView: View {
    @Binding var isAccessibilityGranted: Bool
    @State private var searchKeyCode: UInt16
    @State private var searchModifiers: UInt32
    @State private var clipboardKeyCode: UInt16
    @State private var clipboardModifiers: UInt32

    init(isAccessibilityGranted: Binding<Bool>) {
        _isAccessibilityGranted = isAccessibilityGranted
        let config = HotkeyManager.shared.config
        _searchKeyCode = State(initialValue: config.searchKeyCode)
        _searchModifiers = State(initialValue: config.searchModifiers)
        _clipboardKeyCode = State(initialValue: config.clipboardKeyCode)
        _clipboardModifiers = State(initialValue: config.clipboardModifiers)
    }

    var body: some View {
        Form {
            Section("Hotkey") {
                HStack {
                    Text("搜索面板")
                    Spacer()
                    HotkeyRecorderButton(
                        label: "搜索",
                        keyCode: $searchKeyCode,
                        modifiers: $searchModifiers
                    )
                    .frame(width: 150, height: 24)
                }
                HStack {
                    Text("剪贴板历史")
                    Spacer()
                    HotkeyRecorderButton(
                        label: "剪贴板",
                        keyCode: $clipboardKeyCode,
                        modifiers: $clipboardModifiers
                    )
                    .frame(width: 150, height: 24)
                }
            }

            Section("Permissions") {
                HStack {
                    Text("Accessibility")
                    Spacer()
                    if isAccessibilityGranted {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Granted")
                            .foregroundColor(.green)
                    } else {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                        Button("Grant") {
                            PermissionsManager.shared.openAccessibilitySettings()
                        }
                    }
                }
            }

            Section("Clipboard") {
                Button("Clear Clipboard History") {
                    StorageManager.shared.clearClipboardHistory()
                    ClipboardMonitor.shared.refreshHistory()
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .onChange(of: searchKeyCode) { _ in saveHotkeys() }
        .onChange(of: searchModifiers) { _ in saveHotkeys() }
        .onChange(of: clipboardKeyCode) { _ in saveHotkeys() }
        .onChange(of: clipboardModifiers) { _ in saveHotkeys() }
    }

    private func saveHotkeys() {
        let config = HotkeyConfig(
            searchKeyCode: searchKeyCode,
            searchModifiers: searchModifiers,
            clipboardKeyCode: clipboardKeyCode,
            clipboardModifiers: clipboardModifiers
        )
        HotkeyManager.shared.updateConfig(config)
    }
}

struct SnippetSettingsView: View {
    var body: some View {
        Form {
            Section("Text Expansion") {
                Text("Snippets are triggered by typing the keyword anywhere. Requires Accessibility permission.")
                    .foregroundColor(.secondary)
                    .font(.caption)
            }

            Section("Placeholders") {
                VStack(alignment: .leading, spacing: 4) {
                    placeholderRow("{{date}}", "Current date (yyyy-MM-dd)")
                    placeholderRow("{{time}}", "Current time (HH:mm:ss)")
                    placeholderRow("{{datetime}}", "Date and time")
                    placeholderRow("{{clipboard}}", "Current clipboard content")
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    private func placeholderRow(_ placeholder: String, _ desc: String) -> some View {
        HStack {
            Text(placeholder)
                .font(.body.monospaced())
                .frame(width: 130, alignment: .leading)
            Text(desc)
                .foregroundColor(.secondary)
        }
    }
}

struct AboutView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "command.circle.fill")
                .font(.system(size: 64))
                .foregroundColor(.accentColor)
            Text("小白fred")
                .font(.title)
                .fontWeight(.bold)
            Text("小白fred — 轻量级 macOS 效率工具")
                .foregroundColor(.secondary)
            Text("Version 1.0.0")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
