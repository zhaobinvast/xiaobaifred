import SwiftUI

struct WorkflowListView: View {
    @Binding var searchText: String
    @State private var showEditor = false
    @State private var editingWorkflow: Workflow?

    var filteredWorkflows: [Workflow] {
        let all = StorageManager.shared.fetchAllWorkflows()
        if searchText.isEmpty { return all }
        return all.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.keyword.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if filteredWorkflows.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "gearshape.2")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("No workflows")
                        .foregroundColor(.secondary)
                    Button("Create Workflow") {
                        editingWorkflow = nil
                        showEditor = true
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(filteredWorkflows) { workflow in
                        WorkflowRow(workflow: workflow)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                editingWorkflow = workflow
                                showEditor = true
                            }
                            .contextMenu {
                                Button("Run") {
                                    Task {
                                        _ = await WorkflowRunner.shared.run(workflow: workflow)
                                    }
                                }
                                Button("Edit") {
                                    editingWorkflow = workflow
                                    showEditor = true
                                }
                                Divider()
                                Button("Delete") {
                                    if let id = workflow.id {
                                        StorageManager.shared.deleteWorkflow(id: id)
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
                    editingWorkflow = nil
                    showEditor = true
                }) {
                    Image(systemName: "plus")
                }
                .buttonStyle(.plain)
                .padding(8)
            }
        }
        .sheet(isPresented: $showEditor) {
            WorkflowEditorView(workflow: editingWorkflow)
        }
    }
}

struct WorkflowRow: View {
    let workflow: Workflow

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(workflow.name)
                    .font(.body)
                    .fontWeight(.medium)
                HStack(spacing: 8) {
                    Text(workflow.keyword)
                        .font(.caption.monospaced())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.15))
                        .cornerRadius(4)
                    Text("\(workflow.steps.count) step(s)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            if !workflow.isEnabled {
                Text("Disabled")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
        .padding(.vertical, 2)
    }
}
