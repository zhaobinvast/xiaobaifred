import AppKit
import SwiftUI

enum SearchTab {
    case apps
    case clipboard
    case snippets
    case workflows
}

final class SearchPanelController {
    static let shared = SearchPanelController()

    private var panel: NSPanel?
    private var hostingView: NSHostingView<SearchPanelContent>?
    @Published var currentTab: SearchTab = .apps
    /// 记住呼出面板前的前台应用，用于粘贴回去
    var previousApp: NSRunningApplication?

    private init() {}

    func toggle() {
        if let panel = panel, panel.isVisible {
            hide()
        } else {
            show(tab: .apps)
        }
    }

    func show(tab: SearchTab) {
        currentTab = tab

        // 记住当前前台应用
        previousApp = NSWorkspace.shared.frontmostApplication

        if panel == nil {
            createPanel()
        }

        guard let panel = panel else { return }

        let content = SearchPanelContent(tab: tab, onDismiss: { [weak self] in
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
        // 激活上一个前台应用
        previousApp?.activate()
    }

    private func createPanel() {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 680, height: 460),
            styleMask: [.titled, .closable, .fullSizeContentView, .nonactivatingPanel],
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

struct SearchPanelContent: View {
    @State var tab: SearchTab
    let onDismiss: () -> Void
    @State private var searchText = ""

    var body: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.title2)
                TextField("Search...", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.title2)
                    .onSubmit { handleSearch() }
                    .onExitCommand { onDismiss() }
            }
            .padding(16)

            Divider()

            // Tab bar
            HStack(spacing: 0) {
                tabButton("Apps", icon: "square.grid.2x2", tab: .apps)
                tabButton("Clipboard", icon: "doc.on.clipboard", tab: .clipboard)
                tabButton("Snippets", icon: "text.snippet", tab: .snippets)
                tabButton("Workflows", icon: "gearshape.2", tab: .workflows)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)

            Divider()

            // Content
            Group {
                switch tab {
                case .apps:
                    AppListView(searchText: $searchText, onDismiss: onDismiss)
                case .clipboard:
                    ClipboardHistoryView(searchText: $searchText, onDismiss: onDismiss)
                case .snippets:
                    SnippetListView(searchText: $searchText)
                case .workflows:
                    WorkflowListView(searchText: $searchText)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 680, height: 460)
        .background(.ultraThinMaterial)
    }

    private func tabButton(_ title: String, icon: String, tab: SearchTab) -> some View {
        Button(action: { self.tab = tab }) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                Text(title)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(self.tab == tab ? Color.accentColor.opacity(0.2) : Color.clear)
            .cornerRadius(6)
        }
        .buttonStyle(.plain)
    }

    private func handleSearch() {
        // Check if search matches an app name
        if tab == .apps {
            let matched = AppService.shared.search(searchText)
            if let first = matched.first {
                onDismiss()
                AppService.shared.launch(first)
                return
            }
        }

        // Check if search matches a workflow keyword
        let workflows = StorageManager.shared.fetchAllWorkflows()
        if let workflow = workflows.first(where: { $0.keyword == searchText && $0.isEnabled }) {
            onDismiss()
            Task {
                let results = await WorkflowRunner.shared.run(workflow: workflow)
                await MainActor.run {
                    if let last = results.last, !last.stdout.isEmpty {
                        let pasteboard = NSPasteboard.general
                        pasteboard.clearContents()
                        pasteboard.setString(last.stdout.trimmingCharacters(in: .whitespacesAndNewlines), forType: .string)
                    }
                }
            }
        }
    }
}
