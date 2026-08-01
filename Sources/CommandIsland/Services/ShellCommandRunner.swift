import Foundation

struct ShellRunResult: Sendable {
    let output: String
    let error: String
    let exitCode: Int32
    let passed: Bool
    let explanation: String
}

struct ShellCommandRunner: Sendable {
    private let allowedCommands: Set<String> = [
        "grep", "sed", "awk", "sort", "uniq", "head", "tail", "wc", "cat"
    ]

    func run(command: String, lesson: ShellLesson) async -> ShellRunResult {
        await Task.detached {
            if let rejection = validate(command: command) {
                return ShellRunResult(
                    output: "",
                    error: rejection,
                    exitCode: 126,
                    passed: false,
                    explanation: "命令没有执行。训练场只允许当前课程需要的安全文本命令。"
                )
            }

            let fileManager = FileManager.default
            let sandbox = fileManager.temporaryDirectory
                .appendingPathComponent("CommandIsland", isDirectory: true)
                .appendingPathComponent(UUID().uuidString, isDirectory: true)

            do {
                try fileManager.createDirectory(at: sandbox, withIntermediateDirectories: true)
                for (name, contents) in lesson.files {
                    try contents.write(
                        to: sandbox.appendingPathComponent(name),
                        atomically: true,
                        encoding: .utf8
                    )
                }

                defer { try? fileManager.removeItem(at: sandbox) }

                let escapedPath = sandbox.path
                    .replacingOccurrences(of: "\\", with: "\\\\")
                    .replacingOccurrences(of: "\"", with: "\\\"")
                let profile = """
                (version 1)
                (allow default)
                (deny network*)
                (deny file-write*)
                (allow file-write* (subpath "\(escapedPath)"))
                """

                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/sandbox-exec")
                process.arguments = ["-p", profile, "/bin/zsh", "-f", "-c", command]
                process.currentDirectoryURL = sandbox
                process.standardInput = FileHandle.nullDevice

                let outputPipe = Pipe()
                let errorPipe = Pipe()
                process.standardOutput = outputPipe
                process.standardError = errorPipe

                try process.run()
                let deadline = Date().addingTimeInterval(2)
                while process.isRunning, Date() < deadline {
                    try? await Task.sleep(for: .milliseconds(20))
                }

                if process.isRunning {
                    process.terminate()
                    process.waitUntilExit()
                    return ShellRunResult(
                        output: "",
                        error: "命令运行超过 2 秒，已由训练场停止。",
                        exitCode: 124,
                        passed: false,
                        explanation: "检查命令是否在等待输入，或者 awk 中是否出现了不会结束的循环。"
                    )
                }

                let output = String(
                    data: outputPipe.fileHandleForReading.readDataToEndOfFile(),
                    encoding: .utf8
                ) ?? ""
                let error = String(
                    data: errorPipe.fileHandleForReading.readDataToEndOfFile(),
                    encoding: .utf8
                ) ?? ""
                let passed = normalize(output) == normalize(lesson.expectedOutput)

                return ShellRunResult(
                    output: output,
                    error: error,
                    exitCode: process.terminationStatus,
                    passed: passed,
                    explanation: explanation(
                        output: output,
                        error: error,
                        exitCode: process.terminationStatus,
                        passed: passed
                    )
                )
            } catch {
                try? fileManager.removeItem(at: sandbox)
                return ShellRunResult(
                    output: "",
                    error: error.localizedDescription,
                    exitCode: 1,
                    passed: false,
                    explanation: "训练场启动失败，请重试。"
                )
            }
        }.value
    }

    func validate(command: String) -> String? {
        let trimmed = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "先输入一个命令。" }

        let forbiddenFragments = [
            ";", "&&", "||", "`", "$(", "../", "/etc/", "/Users/", "/System/",
            "/private/", "/Library/", "~/", "$HOME", "${", "$TMPDIR",
            "sudo ", "rm ", "mv ", "cp ", "curl ", "wget ", "ssh ", "nc ",
            "system(", "getline", ">"
        ]
        if let fragment = forbiddenFragments.first(where: {
            trimmed.localizedCaseInsensitiveContains($0)
        }) {
            return "训练场不允许包含“\(fragment)”的命令。"
        }

        let absolutePathPattern = #"(^|[[:space:]|])/[A-Za-z0-9.*_-]"#
        if trimmed.range(of: absolutePathPattern, options: .regularExpression) != nil {
            return "训练场不允许读取或写入绝对路径。"
        }

        for segment in trimmed.split(separator: "|", omittingEmptySubsequences: false) {
            let part = segment.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let executable = part.split(whereSeparator: \.isWhitespace).first else {
                return "管道中缺少命令。"
            }
            guard allowedCommands.contains(String(executable)) else {
                return "“\(executable)”不在当前训练场的允许命令中。"
            }
        }

        return nil
    }

    private func normalize(_ value: String) -> String {
        value
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func explanation(
        output: String,
        error: String,
        exitCode: Int32,
        passed: Bool
    ) -> String {
        if passed {
            return "输出与任务目标一致，岛屿信号已恢复。"
        }
        if exitCode != 0 {
            if error.contains("No such file or directory") {
                return "找不到这个文件。先检查任务区中的文件名和扩展名。"
            }
            return "命令返回状态码 \(exitCode)。阅读上方错误信息，再检查参数与引号。"
        }
        if output.isEmpty {
            return "命令成功运行，但没有产生输出。检查搜索内容、列号或文件名。"
        }
        return "命令已经运行，但结果与目标不同。对照任务文件，观察多了或少了哪些内容。"
    }
}
