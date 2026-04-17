import Foundation
import GRDB

struct Snippet: Codable, Identifiable, FetchableRecord, PersistableRecord {
    var id: Int64?
    var keyword: String
    var expansion: String
    var isEnabled: Bool

    static let databaseTableName = "snippets"

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}
