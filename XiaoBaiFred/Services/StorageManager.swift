import Foundation
import GRDB

final class StorageManager: ObservableObject {
    static let shared = StorageManager()

    private var dbQueue: DatabaseQueue?
    private let historyLimit = 1000

    private init() {}

    func setup() {
        do {
            let fileManager = FileManager.default
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let appDir = appSupport.appendingPathComponent("XiaoBaiFred", isDirectory: true)
            try fileManager.createDirectory(at: appDir, withIntermediateDirectories: true)
            let dbPath = appDir.appendingPathComponent("xiaobaifred.sqlite")

            dbQueue = try DatabaseQueue(path: dbPath.path)
            try migrate()
        } catch {
            print("Database setup failed: \(error)")
        }
    }

    private func migrate() throws {
        guard let db = dbQueue else { return }

        var migrator = DatabaseMigrator()

        migrator.registerMigration("v1") { db in
            try db.create(table: "clipboard_items") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("contentType", .text).notNull()
                t.column("textContent", .text)
                t.column("imageData", .blob)
                t.column("filePath", .text)
                t.column("appSource", .text)
                t.column("createdAt", .datetime).notNull()
            }

            try db.create(table: "snippets") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("keyword", .text).notNull().unique()
                t.column("expansion", .text).notNull()
                t.column("isEnabled", .boolean).notNull().defaults(to: true)
            }

            try db.create(table: "workflows") { t in
                t.autoIncrementedPrimaryKey("id")
                t.column("name", .text).notNull()
                t.column("keyword", .text).notNull().unique()
                t.column("steps", .text).notNull()
                t.column("isEnabled", .boolean).notNull().defaults(to: true)
            }
        }

        try migrator.migrate(db)
    }

    // MARK: - Clipboard

    func saveClipboardItem(_ item: ClipboardItem) {
        guard let db = dbQueue else { return }
        do {
            try db.write { db in
                var mutable = item
                try mutable.insert(db)

                // Enforce history limit
                let count = try ClipboardItem.fetchCount(db)
                if count > historyLimit {
                    let excess = count - historyLimit
                    let oldestIds = try ClipboardItem
                        .order(Column("createdAt").asc)
                        .limit(excess)
                        .fetchAll(db)
                        .compactMap { $0.id }
                    try ClipboardItem.deleteAll(db, keys: oldestIds)
                }
            }
        } catch {
            print("Failed to save clipboard item: \(error)")
        }
    }

    func fetchClipboardHistory(limit: Int = 100) -> [ClipboardItem] {
        guard let db = dbQueue else { return [] }
        do {
            return try db.read { db in
                try ClipboardItem
                    .order(Column("createdAt").desc)
                    .limit(limit)
                    .fetchAll(db)
            }
        } catch {
            print("Failed to fetch clipboard history: \(error)")
            return []
        }
    }

    func deleteClipboardItem(id: Int64) {
        guard let db = dbQueue else { return }
        do {
            _ = try db.write { db in
                try ClipboardItem.deleteOne(db, id: id)
            }
        } catch {
            print("Failed to delete clipboard item: \(error)")
        }
    }

    func clearClipboardHistory() {
        guard let db = dbQueue else { return }
        do {
            _ = try db.write { db in
                try ClipboardItem.deleteAll(db)
            }
        } catch {
            print("Failed to clear clipboard history: \(error)")
        }
    }

    // MARK: - Snippets

    func saveSnippet(_ snippet: Snippet) {
        guard let db = dbQueue else { return }
        do {
            _ = try db.write { db in
                var mutable = snippet
                try mutable.save(db)
            }
        } catch {
            print("Failed to save snippet: \(error)")
        }
    }

    func fetchAllSnippets() -> [Snippet] {
        guard let db = dbQueue else { return [] }
        do {
            return try db.read { db in
                try Snippet.fetchAll(db)
            }
        } catch {
            print("Failed to fetch snippets: \(error)")
            return []
        }
    }

    func deleteSnippet(id: Int64) {
        guard let db = dbQueue else { return }
        do {
            _ = try db.write { db in
                try Snippet.deleteOne(db, id: id)
            }
        } catch {
            print("Failed to delete snippet: \(error)")
        }
    }

    // MARK: - Workflows

    func saveWorkflow(_ workflow: Workflow) {
        guard let db = dbQueue else { return }
        do {
            _ = try db.write { db in
                var mutable = workflow
                try mutable.save(db)
            }
        } catch {
            print("Failed to save workflow: \(error)")
        }
    }

    func fetchAllWorkflows() -> [Workflow] {
        guard let db = dbQueue else { return [] }
        do {
            return try db.read { db in
                try Workflow.fetchAll(db)
            }
        } catch {
            print("Failed to fetch workflows: \(error)")
            return []
        }
    }

    func deleteWorkflow(id: Int64) {
        guard let db = dbQueue else { return }
        do {
            _ = try db.write { db in
                try Workflow.deleteOne(db, id: id)
            }
        } catch {
            print("Failed to delete workflow: \(error)")
        }
    }
}
