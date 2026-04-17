import Foundation
import AppKit

struct AppItem: Identifiable {
    let id: String          // bundleIdentifier
    let name: String
    let url: URL
    let icon: NSImage
    var lastUsed: Date?
}
