import Foundation

actor WorkflowRunner {
    static let shared = WorkflowRunner()

    private init() {}

    struct RunResult {
        let stdout: String
        let stderr: String
        let exitCode: Int32
        let duration: TimeInterval
    }

    func run(workflow: Workflow) async -> [RunResult] {
        var results: [RunResult] = []
        var previousStdout: String? = nil

        for step in workflow.steps {
            let result = await runStep(step, previousStdout: previousStdout)
            results.append(result)

            if result.exitCode != 0 {
                break
            }

            previousStdout = result.stdout
        }

        return results
    }

    private func runStep(_ step: WorkflowStep, previousStdout: String?) async -> RunResult {
        return await withCheckedContinuation { continuation in
            let process = Process()
            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()

            process.executableURL = URL(fileURLWithPath: step.scriptType.executable)
            process.arguments = [step.scriptType.flag, step.script]
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe

            if let prevOut = previousStdout {
                process.environment = ProcessInfo.processInfo.environment
                process.environment?["PREVIOUS_STDOUT"] = prevOut
            }

            let startTime = Date()

            // Timeout: 30 seconds
            let timeoutWorkItem = DispatchWorkItem {
                if process.isRunning {
                    process.terminate()
                }
            }
            DispatchQueue.global().asyncAfter(deadline: .now() + 30, execute: timeoutWorkItem)

            do {
                try process.run()
                process.waitUntilExit()
                timeoutWorkItem.cancel()
            } catch {
                timeoutWorkItem.cancel()
                let duration = Date().timeIntervalSince(startTime)
                continuation.resume(returning: RunResult(
                    stdout: "",
                    stderr: error.localizedDescription,
                    exitCode: -1,
                    duration: duration
                ))
                return
            }

            let duration = Date().timeIntervalSince(startTime)

            let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()

            let stdout = String(data: stdoutData, encoding: .utf8) ?? ""
            let stderr = String(data: stderrData, encoding: .utf8) ?? ""

            continuation.resume(returning: RunResult(
                stdout: stdout,
                stderr: stderr,
                exitCode: process.terminationStatus,
                duration: duration
            ))
        }
    }
}
