import SwiftUI

struct WorkflowEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let workflow: Workflow?

    @State private var name: String = ""
    @State private var keyword: String = ""
    @State private var isEnabled: Bool = true
    @State private var steps: [WorkflowStep] = []
    @State private var runResults: [WorkflowRunner.RunResult] = []
    @State private var isRunning = false

    var isEditing: Bool { workflow != nil }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(isEditing ? "Edit Workflow" : "New Workflow")
                    .font(.headline)
                Spacer()
                Toggle("Enabled", isOn: $isEnabled)
                    .toggleStyle(.switch)
            }
            .padding()

            Divider()

            // Basic info
            Form {
                TextField("Name", text: $name)
                TextField("Keyword (trigger in search)", text: $keyword)
            }
            .formStyle(.grouped)
            .frame(height: 100)

            Divider()

            // Steps
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Steps")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Spacer()
                    Button(action: addStep) {
                        Image(systemName: "plus.circle")
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal)

                if steps.isEmpty {
                    Text("No steps. Click + to add one.")
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding()
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(steps.indices, id: \.self) { index in
                                StepEditorRow(
                                    step: $steps[index],
                                    index: index,
                                    result: index < runResults.count ? runResults[index] : nil,
                                    onDelete: { steps.remove(at: index) }
                                )
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .frame(maxHeight: .infinity)

            Divider()

            // Actions
            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Test Run") { testRun() }
                    .disabled(steps.isEmpty || isRunning)

                Button("Save") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(name.isEmpty || keyword.isEmpty || steps.isEmpty)
            }
            .padding()
        }
        .frame(width: 600, height: 550)
        .onAppear {
            if let w = workflow {
                name = w.name
                keyword = w.keyword
                isEnabled = w.isEnabled
                steps = w.steps
            }
        }
    }

    private func addStep() {
        steps.append(WorkflowStep(
            label: "Step \(steps.count + 1)",
            scriptType: .bash,
            script: ""
        ))
    }

    private func testRun() {
        isRunning = true
        runResults = []
        let testWorkflow = Workflow(
            id: nil,
            name: name,
            keyword: keyword,
            steps: steps,
            isEnabled: true
        )
        Task {
            let results = await WorkflowRunner.shared.run(workflow: testWorkflow)
            await MainActor.run {
                runResults = results
                isRunning = false
            }
        }
    }

    private func save() {
        var w = workflow ?? Workflow(id: nil, name: "", keyword: "", steps: [], isEnabled: true)
        w.name = name
        w.keyword = keyword
        w.isEnabled = isEnabled
        w.steps = steps
        StorageManager.shared.saveWorkflow(w)
        dismiss()
    }
}

struct StepEditorRow: View {
    @Binding var step: WorkflowStep
    let index: Int
    let result: WorkflowRunner.RunResult?
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Step \(index + 1)")
                    .font(.caption)
                    .fontWeight(.medium)

                Picker("", selection: $step.scriptType) {
                    ForEach(WorkflowStep.ScriptType.allCases, id: \.self) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .frame(width: 140)

                Spacer()

                TextField("Label", text: $step.label)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 120)

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
            }

            TextEditor(text: $step.script)
                .font(.body.monospaced())
                .frame(height: 60)
                .border(Color.secondary.opacity(0.3))

            if let result = result {
                HStack(spacing: 8) {
                    Image(systemName: result.exitCode == 0 ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(result.exitCode == 0 ? .green : .red)
                    Text("Exit: \(result.exitCode)")
                        .font(.caption.monospaced())
                    Text(String(format: "%.2fs", result.duration))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                if !result.stdout.isEmpty {
                    Text(result.stdout.prefix(200))
                        .font(.caption.monospaced())
                        .foregroundColor(.secondary)
                        .lineLimit(3)
                }
                if !result.stderr.isEmpty {
                    Text(result.stderr.prefix(200))
                        .font(.caption.monospaced())
                        .foregroundColor(.red)
                        .lineLimit(2)
                }
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(8)
    }
}
