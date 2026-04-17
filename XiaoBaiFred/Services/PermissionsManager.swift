import AppKit

final class PermissionsManager {
    static let shared = PermissionsManager()

    private init() {}

    func checkAndRequest() {
        if !AXIsProcessTrusted() {
            // 系统会自动弹出"允许辅助功能"的提示
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(options)

            // 额外弹窗引导用户
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.showPermissionAlert()
            }
        }
    }

    private func showPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = "需要辅助功能权限"
        alert.informativeText = "小白fred 需要「辅助功能」权限来实现 Snippets 文本扩展和模拟键盘输入。\n\n请在 系统设置 → 隐私与安全性 → 辅助功能 中启用。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "打开系统设置")
        alert.addButton(withTitle: "稍后")

        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            openAccessibilitySettings()
        }
    }

    func openAccessibilitySettings() {
        // macOS 13+ 使用新的 URL scheme
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func isAccessibilityGranted() -> Bool {
        return AXIsProcessTrusted()
    }
}
