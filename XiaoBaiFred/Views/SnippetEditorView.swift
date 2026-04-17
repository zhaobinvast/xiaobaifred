import SwiftUI

struct SnippetEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let snippet: Snippet?
    let onSave: () -> Void

    @State private var keyword: String = ""
    @State private var expansion: String = ""
    @State private var isEnabled: Bool = true

    var isEditing: Bool { snippet != nil }

    var body: some View {
        VStack(spacing: 16) {
            Text(isEditing ? "Edit Snippet" : "New Snippet")
                .font(.headline)

            Form {
                TextField("Keyword (e.g. !email)", text: $keyword)
                    .textFieldStyle(.roundedBorder)

                VStack(alignment: .leading) {
                    Text("Expansion")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    TextEditor(text: $expansion)
                        .font(.body.monospaced())
                        .frame(minHeight: 80)
                        .border(Color.secondary.opacity(0.3))
                }

                Toggle("Enabled", isOn: $isEnabled)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Placeholders:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("{{date}} — current date")
                        .font(.caption2).foregroundColor(.secondary)
                    Text("{{time}} — current time")
                        .font(.caption2).foregroundColor(.secondary)
                    Text("{{datetime}} — date and time")
                        .font(.caption2).foregroundColor(.secondary)
                    Text("{{clipboard}} — clipboard content")
                        .font(.caption2).foregroundColor(.secondary)
                }
            }
            .formStyle(.grouped)

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(keyword.isEmpty || expansion.isEmpty)
            }
        }
        .padding()
        .frame(width: 400, height: 360)
        .onAppear {
            if let s = snippet {
                keyword = s.keyword
                expansion = s.expansion
                isEnabled = s.isEnabled
            }
        }
    }

    private func save() {
        var s = snippet ?? Snippet(keyword: "", expansion: "", isEnabled: true)
        s.keyword = keyword
        s.expansion = expansion
        s.isEnabled = isEnabled
        StorageManager.shared.saveSnippet(s)
        onSave()
        dismiss()
    }
}
