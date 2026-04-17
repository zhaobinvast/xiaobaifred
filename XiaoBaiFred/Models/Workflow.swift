import Foundation
import GRDB

struct Workflow: Codable, Identifiable, FetchableRecord, PersistableRecord {
    var id: Int64?
    var name: String
    var keyword: String
    var steps: [WorkflowStep]
    var isEnabled: Bool

    static let databaseTableName = "workflows"

    mutating func didInsert(_ inserted: InsertionSuccess) {
        id = inserted.rowID
    }
}

struct WorkflowStep: Codable {
    var label: String
    var scriptType: ScriptType
    var script: String

    enum ScriptType: String, Codable, CaseIterable {
        case bash
        case javascript
        case python
        case applescript

        var executable: String {
            switch self {
            case .bash: return "/bin/bash"
            case .javascript: return "/usr/local/bin/node"
            case .python: return "/usr/bin/python3"
            case .applescript: return "/usr/bin/osascript"
            }
        }

        var flag: String {
            switch self {
            case .bash: return "-c"
            case .javascript: return "-e"
            case .python: return "-c"
            case .applescript: return "-e"
            }
        }

        var displayName: String {
            switch self {
            case .bash: return "Shell/Bash"
            case .javascript: return "JavaScript"
            case .python: return "Python"
            case .applescript: return "AppleScript"
            }
        }
    }
}
