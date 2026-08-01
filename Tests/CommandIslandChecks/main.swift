import Foundation

@main
enum CommandIslandChecks {
    static func main() async {
        var failures: [String] = []
        var checks = 0

        func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
            checks += 1
            if condition() {
                print("✓ \(message)")
            } else {
                print("✗ \(message)")
                failures.append(message)
            }
        }

        var lineEngine = VimMotionEngine(
            lines: ["    alpha beta"],
            cursor: CursorPosition(row: 0, column: 7)
        )
        lineEngine.handle("$")
        expect(lineEngine.cursor == CursorPosition(row: 0, column: 13), "$ 到达行尾")
        lineEngine.handle("0")
        expect(lineEngine.cursor == CursorPosition(row: 0, column: 0), "0 到达物理行首")
        lineEngine.handle("^")
        expect(lineEngine.cursor == CursorPosition(row: 0, column: 4), "^ 到达内容行首")

        var fileEngine = VimMotionEngine(
            lines: ["first", "    middle", "last"],
            cursor: CursorPosition(row: 1, column: 6)
        )
        fileEngine.handle("g")
        fileEngine.handle("g")
        expect(fileEngine.cursor == CursorPosition(row: 0, column: 0), "gg 到达文件头")
        fileEngine.handle("G")
        expect(fileEngine.cursor == CursorPosition(row: 2, column: 0), "G 到达文件尾")

        var countEngine = VimMotionEngine(
            lines: ["one", "two", "three", "four"],
            cursor: CursorPosition(row: 0, column: 0)
        )
        countEngine.handle("3")
        countEngine.handle("G")
        expect(countEngine.cursor == CursorPosition(row: 2, column: 0), "3G 到达第 3 行")

        let allIDs = Curriculum.vimLessons.map(\.id) + Curriculum.shellLessons.map(\.id)
        expect(Set(allIDs).count == allIDs.count, "课程 ID 唯一")

        for lesson in Curriculum.vimLessons {
            var engine = VimMotionEngine(lines: lesson.lines, cursor: lesson.start)
            for character in lesson.command {
                engine.handle(String(character))
            }
            expect(engine.cursor == lesson.target, "\(lesson.title) 的目标可以通过 \(lesson.command) 到达")
        }

        let runner = ShellCommandRunner()
        expect(runner.validate(command: "grep ERROR access.log") == nil, "允许 grep 练习命令")
        expect(runner.validate(command: "grep ERROR access.log | wc -l") == nil, "允许安全管道")
        expect(runner.validate(command: "rm -rf .") != nil, "拦截 rm")
        expect(runner.validate(command: "cat /etc/passwd") != nil, "拦截系统绝对路径")
        expect(runner.validate(command: "cat /private/var/log/system.log") != nil, "拦截其他绝对路径")
        expect(runner.validate(command: "cat ~/.ssh/config") != nil, "拦截用户目录缩写")
        expect(runner.validate(command: "cat $HOME/.ssh/config") != nil, "拦截 HOME 环境变量")
        expect(runner.validate(command: "grep x ../secret") != nil, "拦截目录逃逸")
        expect(runner.validate(command: "curl example.com") != nil, "拦截网络命令")
        expect(runner.validate(command: "awk '{ system(\"ls\") }' file") != nil, "拦截 awk system")

        for lesson in Curriculum.shellLessons {
            let result = await runner.run(command: lesson.solution, lesson: lesson)
            expect(result.passed, "\(lesson.module.shortTitle) · \(lesson.title) 标准解法在沙盒中通过")
            expect(result.exitCode == 0, "\(lesson.module.shortTitle) · \(lesson.title) 返回状态码 0")
        }

        var performance = LessonPerformance(id: "vim-line-end")
        performance.record(seconds: 8, succeeded: true, timedOut: false)
        performance.record(seconds: 12, succeeded: true, timedOut: false)
        performance.record(seconds: 20, succeeded: false, timedOut: true)
        expect(performance.attempts == 3, "统计会记录全部尝试")
        expect(performance.successes == 2, "统计会记录成功次数")
        expect(performance.averageSeconds == 10, "统计会计算平均成功耗时")
        expect(performance.bestSeconds == 8, "统计会记录最佳耗时")
        expect(performance.timeouts == 1, "统计会记录超时次数")

        print("\n完成 \(checks) 项检查，失败 \(failures.count) 项。")
        if !failures.isEmpty {
            print("失败项目：")
            failures.forEach { print("- \($0)") }
            exit(1)
        }
    }
}
