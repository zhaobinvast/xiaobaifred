import Foundation

struct PlaceholderParser {
    static func parse(_ text: String) -> String {
        var result = text

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        result = result.replacingOccurrences(of: "{{date}}", with: dateFormatter.string(from: Date()))

        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm:ss"
        result = result.replacingOccurrences(of: "{{time}}", with: timeFormatter.string(from: Date()))

        let datetimeFormatter = DateFormatter()
        datetimeFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        result = result.replacingOccurrences(of: "{{datetime}}", with: datetimeFormatter.string(from: Date()))

        if let clipboardText = NSPasteboard.general.string(forType: .string) {
            result = result.replacingOccurrences(of: "{{clipboard}}", with: clipboardText)
        }

        return result
    }
}

#if canImport(AppKit)
import AppKit
#endif
