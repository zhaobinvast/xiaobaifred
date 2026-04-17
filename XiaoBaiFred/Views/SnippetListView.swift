import SwiftUI

struct SnippetListView: View {
    @Binding var searchText: String
    @StateObject private var engine = SnippetEngine.shared
    @State private var showEditor = false
    @State private var editingSnippet: Snippet?

    var filteredSnippets: [Snippet] {
        let all = StorageManager.shared.fetchAllSnippets()
        if searchText.isEmpty { return all }
        return all.filter {
            $0.keyword.localizedCaseInsensitiveContains(searchText) ||
            $0.expansion.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if filteredSnippets.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "text.snippet")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("No snippets")
                        .foregroundColor(.secondary)
                    Button("Create Snippet") {
                        editingSnippet = nil
                        showEditor = true
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(filteredSnippets) { snippet in
                        SnippetRow(snippet: snippet)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                editingSnippet = snippet
                                showEditor = true
                            }
                            .contextMenu {
                                Button("Edit") {
                                    editingSnippet = snippet
                                    showEditor = true
                                }
                                Button("Delete") {
                                    if let id = snippet.id {
                                        StorageManager.shared.deleteSnippet(id: id)
                                        engine.refreshSnippets()
                                    }
                                }
                            }
                    }
                }
                .listStyle(.plain)
            }

            Divider()

            HStack {
                Spacer()
                Button(action: {
                    editingSnippet = nil
                    showEditor = true
                }) {
                    Image(systemName: "plus")
                }
                .buttonStyle(.plain)
                .padding(8)
            }
        }
        .sheet(isPresented: $showEditor) {
            SnippetEditorView(snippet: editingSnippet, onSave: {
                engine.refreshSnippets()
            })
        }
    }
}

struct SnippetRow: View {
    let snippet: Snippet

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(snippet.keyword)
                    .font(.body.monospaced())
                    .fontWeight(.medium)
                Text(snippet.expansion)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if !snippet.isEnabled {
                Text("Disabled")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
        .padding(.vertical, 2)
    }
}
