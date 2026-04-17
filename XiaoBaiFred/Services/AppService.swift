import AppKit
import Combine

final class AppService: ObservableObject {
    static let shared = AppService()

    @Published var apps: [AppItem] = []

    private let usageKey = "com.xiaobaifred.appUsage"
    private var observer: NSObjectProtocol?

    private init() {
        loadApps()
        startObservingAppActivation()
    }

    // MARK: - Load installed apps

    func loadApps() {
        var seen = Set<String>()
        var items: [AppItem] = []
        let usageRecords = loadUsageRecords()

        let dirs = [
            "/Applications",
            "/System/Applications",
            NSHomeDirectory() + "/Applications"
        ]

        for dir in dirs {
            guard let enumerator = FileManager.default.enumerator(
                at: URL(fileURLWithPath: dir),
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for case let fileURL as URL in enumerator {
                guard fileURL.pathExtension == "app" else { continue }
                // Don't recurse into .app bundles
                enumerator.skipDescendants()

                guard let bundle = Bundle(url: fileURL),
                      let bundleId = bundle.bundleIdentifier,
                      !seen.contains(bundleId) else { continue }

                seen.insert(bundleId)

                let name = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
                    ?? bundle.object(forInfoDictionaryKey: "CFBundleName") as? String
                    ?? fileURL.deletingPathExtension().lastPathComponent

                let icon = NSWorkspace.shared.icon(forFile: fileURL.path)
                icon.size = NSSize(width: 32, height: 32)

                items.append(AppItem(
                    id: bundleId,
                    name: name,
                    url: fileURL,
                    icon: icon,
                    lastUsed: usageRecords[bundleId]
                ))
            }
        }

        // Sort: recently used first, then alphabetical
        items.sort { a, b in
            switch (a.lastUsed, b.lastUsed) {
            case let (aDate?, bDate?):
                return aDate > bDate
            case (.some, .none):
                return true
            case (.none, .some):
                return false
            case (.none, .none):
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
        }

        DispatchQueue.main.async {
            self.apps = items
        }
    }

    // MARK: - App activation tracking

    private func startObservingAppActivation() {
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleId = app.bundleIdentifier else { return }
            self?.recordUsage(bundleId: bundleId)
        }
    }

    private func recordUsage(bundleId: String) {
        var records = loadUsageRecords()
        records[bundleId] = Date()
        UserDefaults.standard.set(
            records.mapValues { $0.timeIntervalSince1970 },
            forKey: usageKey
        )

        // Update in-memory
        if let index = apps.firstIndex(where: { $0.id == bundleId }) {
            apps[index].lastUsed = Date()
        }
    }

    private func loadUsageRecords() -> [String: Date] {
        guard let raw = UserDefaults.standard.dictionary(forKey: usageKey) as? [String: Double] else {
            return [:]
        }
        return raw.mapValues { Date(timeIntervalSince1970: $0) }
    }

    // MARK: - Search

    func search(_ query: String) -> [AppItem] {
        if query.isEmpty { return apps }
        return apps.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    // MARK: - Launch

    func launch(_ item: AppItem) {
        recordUsage(bundleId: item.id)
        NSWorkspace.shared.openApplication(
            at: item.url,
            configuration: NSWorkspace.OpenConfiguration()
        )
        loadApps()
    }
}
