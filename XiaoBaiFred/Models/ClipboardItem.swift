import Foundation
import GRDB

struct ClipboardItem: Codable, Identifiable, FetchableRecord, PersistableRecord {
    var id: Int64?
    var contentType: ContentType
    var textContent: String?
    var imageData: Data?
    var filePath: String?
    var appSource: String?
    var createdAt: Date

    enum ContentType: String, Codable {
        case text, image, file
    }

    static let databaseTableName = "clipboard_items"

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}
