import Foundation

struct CursorPosition: Equatable, Sendable {
    var row: Int
    var column: Int
}

struct VimLesson: Identifiable, Sendable {
    let id: String
    let title: String
    let mission: String
    let lines: [String]
    let start: CursorPosition
    let target: CursorPosition
    let expectedLines: [String]?
    let command: String
    let commandName: String
    let hints: [String]
    let xp: Int

    init(
        id: String,
        title: String,
        mission: String,
        lines: [String],
        start: CursorPosition,
        target: CursorPosition,
        expectedLines: [String]? = nil,
        command: String,
        commandName: String,
        hints: [String],
        xp: Int
    ) {
        self.id = id
        self.title = title
        self.mission = mission
        self.lines = lines
        self.start = start
        self.target = target
        self.expectedLines = expectedLines
        self.command = command
        self.commandName = commandName
        self.hints = hints
        self.xp = xp
    }

    func isSatisfied(by engine: VimMotionEngine) -> Bool {
        engine.cursor == target && (expectedLines == nil || engine.lines == expectedLines)
    }
}

struct ShellLesson: Identifiable, Sendable {
    let id: String
    let module: TrainingModule
    let title: String
    let mission: String
    let files: [String: String]
    let expectedOutput: String
    let solution: String
    let exampleShape: String
    let hints: [String]
    let xp: Int
}

extension VimLesson {
    var challengeSeconds: Int {
        switch id {
        case "vim-left", "vim-right", "vim-up", "vim-down",
             "vim-line-end", "vim-line-start", "vim-content-start":
            20
        case "vim-delete-line", "vim-delete-word", "vim-yank-paste", "vim-undo":
            35
        default:
            30
        }
    }
}

extension ShellLesson {
    var challengeSeconds: Int {
        switch module {
        case .grep: 45
        case .sed: 60
        case .awk: 75
        case .overview, .statistics, .vim: 45
        }
    }
}

enum Curriculum {
    static let vimLessons: [VimLesson] = [
        VimLesson(
            id: "vim-left",
            title: "向左一步",
            mission: "不用方向键，把光标向左移动一个字符。",
            lines: ["beacon"],
            start: CursorPosition(row: 0, column: 3),
            target: CursorPosition(row: 0, column: 2),
            command: "h",
            commandName: "左移一个字符",
            hints: ["基础移动键位在主键盘中间。", "它位于 j 的左边。", "按 h。"],
            xp: 20
        ),
        VimLesson(
            id: "vim-down",
            title: "下降一行",
            mission: "保持当前列，把光标移动到下一行。",
            lines: ["dock", "mine", "core"],
            start: CursorPosition(row: 0, column: 2),
            target: CursorPosition(row: 1, column: 2),
            command: "j",
            commandName: "下移一行",
            hints: ["Vim 的上下移动键紧挨在一起。", "j 的形状像向下的钩子。", "按 j。"],
            xp: 20
        ),
        VimLesson(
            id: "vim-up",
            title: "上升一行",
            mission: "保持当前列，把光标移动到上一行。",
            lines: ["dock", "mine", "core"],
            start: CursorPosition(row: 2, column: 2),
            target: CursorPosition(row: 1, column: 2),
            command: "k",
            commandName: "上移一行",
            hints: ["它和向下移动键相邻。", "使用 j 右边的键。", "按 k。"],
            xp: 20
        ),
        VimLesson(
            id: "vim-right",
            title: "向右一步",
            mission: "不用方向键，把光标向右移动一个字符。",
            lines: ["beacon"],
            start: CursorPosition(row: 0, column: 2),
            target: CursorPosition(row: 0, column: 3),
            command: "l",
            commandName: "右移一个字符",
            hints: ["它是 h j k l 中最右边的键。", "目标就在当前字符右侧。", "按 l。"],
            xp: 20
        ),
        VimLesson(
            id: "vim-line-end",
            title: "抵达行尾",
            mission: "不用连续按 l，用一个命令移动到当前行最后一个字符。",
            lines: [
                "func launchMission() {",
                "    let destination = \"Search Forest\"",
                "    print(destination)",
                "}"
            ],
            start: CursorPosition(row: 1, column: 4),
            target: CursorPosition(row: 1, column: 36),
            command: "$",
            commandName: "当前行末尾",
            hints: [
                "Vim 有一个符号可以直接表示一行的末尾。",
                "它也是 Shell 中经常出现的美元符号。",
                "按 Shift + 4，输入 $。"
            ],
            xp: 30
        ),
        VimLesson(
            id: "vim-line-start",
            title: "返回行首",
            mission: "用一个命令回到当前行的第一个字符。",
            lines: [
                "server=command-island.local",
                "status=ready",
                "players=1"
            ],
            start: CursorPosition(row: 1, column: 11),
            target: CursorPosition(row: 1, column: 0),
            command: "0",
            commandName: "物理行首",
            hints: [
                "这个命令看起来像起点。",
                "它会到物理行首，包括缩进之前。",
                "按数字 0。"
            ],
            xp: 30
        ),
        VimLesson(
            id: "vim-content-start",
            title: "越过缩进",
            mission: "移动到当前行第一个非空白字符，不要停在缩进前。",
            lines: [
                "struct Beacon {",
                "        let signal = \"online\"",
                "}"
            ],
            start: CursorPosition(row: 1, column: 25),
            target: CursorPosition(row: 1, column: 8),
            command: "^",
            commandName: "内容行首",
            hints: [
                "0 会到物理行首，但这次需要越过前面的空格。",
                "寻找键盘上向上的符号。",
                "按 Shift + 6，输入 ^。"
            ],
            xp: 40
        ),
        VimLesson(
            id: "vim-file-start",
            title: "传送到文件头",
            mission: "从文件底部直接回到第一行。",
            lines: [
                "# Command Island",
                "",
                "sector: lighthouse",
                "signal: stable",
                "mission: cursor-training",
                "status: ready"
            ],
            start: CursorPosition(row: 5, column: 7),
            target: CursorPosition(row: 0, column: 0),
            command: "gg",
            commandName: "文件开头",
            hints: [
                "这是一个由两个相同按键组成的命令。",
                "先按一次 g，Vim 会等待第二个按键。",
                "连续按两次 g。"
            ],
            xp: 50
        ),
        VimLesson(
            id: "vim-file-end",
            title: "跃迁到文件尾",
            mission: "从第一行直接移动到文件最后一行。",
            lines: [
                "checkpoint: dock",
                "checkpoint: forest",
                "checkpoint: workshop",
                "checkpoint: mine",
                "checkpoint: lighthouse",
                "destination: island-core"
            ],
            start: CursorPosition(row: 0, column: 0),
            target: CursorPosition(row: 5, column: 0),
            command: "G",
            commandName: "文件结尾",
            hints: [
                "文件开头是 gg，文件结尾使用它的大写形式。",
                "这次只需要一个按键。",
                "按 Shift + G。"
            ],
            xp: 50
        ),
        VimLesson(
            id: "vim-next-word",
            title: "跳到下个单词",
            mission: "从 alpha 的开头跳到 beta 的开头。",
            lines: ["alpha beta gamma"],
            start: CursorPosition(row: 0, column: 0),
            target: CursorPosition(row: 0, column: 6),
            command: "w",
            commandName: "下个单词开头",
            hints: ["这个命令来自 word。", "它会越过当前单词和空格。", "按 w。"],
            xp: 35
        ),
        VimLesson(
            id: "vim-previous-word",
            title: "退回上个单词",
            mission: "从 gamma 的开头退回 beta 的开头。",
            lines: ["alpha beta gamma"],
            start: CursorPosition(row: 0, column: 11),
            target: CursorPosition(row: 0, column: 6),
            command: "b",
            commandName: "上个单词开头",
            hints: ["这个命令来自 back。", "它会向后寻找单词边界。", "按 b。"],
            xp: 35
        ),
        VimLesson(
            id: "vim-word-end",
            title: "抵达词尾",
            mission: "从 alpha 的开头移动到这个单词的最后一个字符。",
            lines: ["alpha beta gamma"],
            start: CursorPosition(row: 0, column: 0),
            target: CursorPosition(row: 0, column: 4),
            command: "e",
            commandName: "当前单词结尾",
            hints: ["这个命令来自 end。", "它会停在单词最后一个字符。", "按 e。"],
            xp: 35
        ),
        VimLesson(
            id: "vim-delete-character",
            title: "清除错误字符",
            mission: "删除 beacon 中多出来的 x。",
            lines: ["beacxon"],
            start: CursorPosition(row: 0, column: 4),
            target: CursorPosition(row: 0, column: 4),
            expectedLines: ["beacon"],
            command: "x",
            commandName: "删除当前字符",
            hints: ["不需要进入插入模式。", "这个键像在错误字符上画叉。", "按 x。"],
            xp: 45
        ),
        VimLesson(
            id: "vim-delete-line",
            title: "移除整行",
            mission: "删除中间的 remove me 整行。",
            lines: ["keep", "remove me", "keep too"],
            start: CursorPosition(row: 1, column: 3),
            target: CursorPosition(row: 1, column: 3),
            expectedLines: ["keep", "keep too"],
            command: "dd",
            commandName: "删除当前行",
            hints: ["删除操作以 d 开头。", "重复操作符表示作用于整行。", "连续按两次 d。"],
            xp: 55
        ),
        VimLesson(
            id: "vim-delete-to-end",
            title: "清理行尾",
            mission: "保留 status: ready，删除光标后的 TODO。",
            lines: ["status: ready TODO"],
            start: CursorPosition(row: 0, column: 14),
            target: CursorPosition(row: 0, column: 13),
            expectedLines: ["status: ready "],
            command: "D",
            commandName: "删除到行尾",
            hints: ["这是 d 的大写快捷命令。", "它会从光标删到当前行末尾。", "按 Shift + D。"],
            xp: 50
        ),
        VimLesson(
            id: "vim-delete-word",
            title: "删除一个单词",
            mission: "从 alpha stale beta 中删除 stale 和它后面的空格。",
            lines: ["alpha stale beta"],
            start: CursorPosition(row: 0, column: 6),
            target: CursorPosition(row: 0, column: 6),
            expectedLines: ["alpha beta"],
            command: "dw",
            commandName: "删除到下个词首",
            hints: ["先输入删除操作符 d。", "再用移动命令 w 指定范围。", "依次按 d、w。"],
            xp: 60
        ),
        VimLesson(
            id: "vim-yank-paste",
            title: "复制并粘贴一行",
            mission: "复制 alpha，并把副本粘贴到它的下一行。",
            lines: ["alpha", "beta"],
            start: CursorPosition(row: 0, column: 0),
            target: CursorPosition(row: 1, column: 0),
            expectedLines: ["alpha", "alpha", "beta"],
            command: "yyp",
            commandName: "复制当前行并向下粘贴",
            hints: ["yank 是 Vim 对复制的称呼。", "yy 复制整行，p 在下方粘贴。", "依次输入 y、y、p。"],
            xp: 70
        ),
        VimLesson(
            id: "vim-undo",
            title: "撤销误删",
            mission: "先按 x 模拟误删，再用撤销命令恢复原文。",
            lines: ["beacxon"],
            start: CursorPosition(row: 0, column: 4),
            target: CursorPosition(row: 0, column: 4),
            expectedLines: ["beacxon"],
            command: "xu",
            commandName: "撤销上一次编辑",
            hints: ["第一步按 x 删除字符。", "undo 的首字母就是撤销键。", "依次按 x、u。"],
            xp: 60
        )
    ]

    static let shellLessons: [ShellLesson] = [
        ShellLesson(
            id: "grep-errors",
            module: .grep,
            title: "捕捉错误信号",
            mission: "从 access.log 中找出所有包含 ERROR 的行。",
            files: [
                "access.log": """
                INFO island booted
                ERROR beacon offline
                INFO retry scheduled
                ERROR route not found
                INFO patrol complete
                """
            ],
            expectedOutput: """
            ERROR beacon offline
            ERROR route not found
            """,
            solution: "grep \"ERROR\" access.log",
            exampleShape: "grep \"要搜索的内容\" 文件名",
            hints: [
                "使用文本搜索命令 grep。",
                "搜索内容是 ERROR，文件是 access.log。",
                "输入：grep \"ERROR\" access.log"
            ],
            xp: 40
        ),
        ShellLesson(
            id: "grep-ignore-case",
            module: .grep,
            title: "忽略大小写搜索",
            mission: "找出 signals.log 中大小写不同的所有 warning。",
            files: [
                "signals.log": """
                INFO beacon ready
                warning battery low
                WARNING route unstable
                WarnIng fog detected
                """
            ],
            expectedOutput: """
            warning battery low
            WARNING route unstable
            WarnIng fog detected
            """,
            solution: "grep -i \"warning\" signals.log",
            exampleShape: "grep -i \"关键词\" 文件名",
            hints: ["grep 的 -i 选项会忽略大小写。", "关键词是 warning。", "输入：grep -i \"warning\" signals.log"],
            xp: 45
        ),
        ShellLesson(
            id: "grep-count",
            module: .grep,
            title: "统计错误数量",
            mission: "使用管道统计 access.log 中 ERROR 行的数量。",
            files: [
                "access.log": """
                INFO island booted
                ERROR beacon offline
                INFO retry scheduled
                ERROR route not found
                """
            ],
            expectedOutput: "2",
            solution: "grep \"ERROR\" access.log | wc -l",
            exampleShape: "grep \"关键词\" 文件名 | wc -l",
            hints: ["先用 grep 找出 ERROR。", "把结果通过管道交给 wc。", "输入：grep \"ERROR\" access.log | wc -l"],
            xp: 55
        ),
        ShellLesson(
            id: "grep-exclude",
            module: .grep,
            title: "排除调试噪音",
            mission: "输出 app.log 中所有不包含 DEBUG 的行。",
            files: [
                "app.log": """
                INFO launch
                DEBUG cache miss
                WARN slow route
                DEBUG retry=1
                INFO ready
                """
            ],
            expectedOutput: """
            INFO launch
            WARN slow route
            INFO ready
            """,
            solution: "grep -v \"DEBUG\" app.log",
            exampleShape: "grep -v \"要排除的内容\" 文件名",
            hints: ["-v 表示反向选择。", "需要排除 DEBUG。", "输入：grep -v \"DEBUG\" app.log"],
            xp: 50
        ),
        ShellLesson(
            id: "sed-replace",
            module: .sed,
            title: "修复发布状态",
            mission: "将 notes.txt 输出中的所有 draft 替换为 published，不修改原文件。",
            files: [
                "notes.txt": """
                island-map: draft
                lighthouse-guide: published
                shell-handbook: draft
                """
            ],
            expectedOutput: """
            island-map: published
            lighthouse-guide: published
            shell-handbook: published
            """,
            solution: "sed 's/draft/published/g' notes.txt",
            exampleShape: "sed 's/旧内容/新内容/g' 文件名",
            hints: [
                "sed 的 s 命令可以执行替换。",
                "g 表示替换每一行中的所有匹配项。",
                "输入：sed 's/draft/published/g' notes.txt"
            ],
            xp: 50
        ),
        ShellLesson(
            id: "sed-first-only",
            module: .sed,
            title: "只替换首个信号",
            mission: "每行只把第一个 red 替换为 blue。",
            files: [
                "colors.txt": """
                red red
                green red red
                """
            ],
            expectedOutput: """
            blue red
            green blue red
            """,
            solution: "sed 's/red/blue/' colors.txt",
            exampleShape: "sed 's/旧内容/新内容/' 文件名",
            hints: ["不要加 g，否则会替换一行中的全部匹配。", "使用最基本的 s 命令。", "输入：sed 's/red/blue/' colors.txt"],
            xp: 50
        ),
        ShellLesson(
            id: "sed-delete-empty",
            module: .sed,
            title: "清除空白航道",
            mission: "删除 route.txt 中的所有空行并输出结果。",
            files: [
                "route.txt": """
                dock

                forest

                lighthouse
                """
            ],
            expectedOutput: """
            dock
            forest
            lighthouse
            """,
            solution: "sed '/^$/d' route.txt",
            exampleShape: "sed '/匹配规则/d' 文件名",
            hints: ["d 表示删除匹配的行。", "^$ 表示从行首直接到行尾，也就是空行。", "输入：sed '/^$/d' route.txt"],
            xp: 60
        ),
        ShellLesson(
            id: "sed-print-range",
            module: .sed,
            title: "截取航线片段",
            mission: "只输出 route.txt 的第 2 到第 3 行。",
            files: [
                "route.txt": """
                dock
                forest
                mine
                lighthouse
                core
                """
            ],
            expectedOutput: """
            forest
            mine
            """,
            solution: "sed -n '2,3p' route.txt",
            exampleShape: "sed -n '起始行,结束行p' 文件名",
            hints: ["-n 会关闭默认输出。", "p 表示打印指定范围。", "输入：sed -n '2,3p' route.txt"],
            xp: 60
        ),
        ShellLesson(
            id: "awk-total",
            module: .awk,
            title: "统计能量晶体",
            mission: "sales.csv 以逗号分隔，使用 awk 将第二列数字求和并输出。",
            files: [
                "sales.csv": """
                cyan,12
                amber,8
                mint,15
                """
            ],
            expectedOutput: "35",
            solution: "awk -F, '{ total += $2 } END { print total }' sales.csv",
            exampleShape: "awk -F, '{ total += $2 } END { print total }' 文件名",
            hints: [
                "-F, 可以告诉 awk 使用逗号分列。",
                "$2 表示第二列，END 会在处理完所有行后执行。",
                "输入：awk -F, '{ total += $2 } END { print total }' sales.csv"
            ],
            xp: 60
        ),
        ShellLesson(
            id: "awk-filter",
            module: .awk,
            title: "筛选高能晶体",
            mission: "输出 crystals.csv 中第二列大于等于 10 的整行。",
            files: [
                "crystals.csv": """
                cyan,12
                amber,8
                mint,15
                """
            ],
            expectedOutput: """
            cyan,12
            mint,15
            """,
            solution: "awk -F, '10 <= $2 { print }' crystals.csv",
            exampleShape: "awk -F, '条件 <= $2 { print }' 文件名",
            hints: ["-F, 使用逗号分列。", "$2 是第二列，可以直接比较数字。", "输入：awk -F, '10 <= $2 { print }' crystals.csv"],
            xp: 60
        ),
        ShellLesson(
            id: "awk-column",
            module: .awk,
            title: "提取晶体名称",
            mission: "只输出 crystals.csv 的第一列名称。",
            files: [
                "crystals.csv": """
                cyan,12
                amber,8
                mint,15
                """
            ],
            expectedOutput: """
            cyan
            amber
            mint
            """,
            solution: "awk -F, '{ print $1 }' crystals.csv",
            exampleShape: "awk -F, '{ print $列号 }' 文件名",
            hints: ["先用 -F, 设置分隔符。", "$1 代表第一列。", "输入：awk -F, '{ print $1 }' crystals.csv"],
            xp: 55
        ),
        ShellLesson(
            id: "awk-average",
            module: .awk,
            title: "计算平均能量",
            mission: "计算 crystals.csv 第二列的平均值并输出。",
            files: [
                "crystals.csv": """
                cyan,12
                amber,9
                mint,15
                """
            ],
            expectedOutput: "12",
            solution: "awk -F, '{ total += $2 } { count++ } END { print total/count }' crystals.csv",
            exampleShape: "awk -F, '{ 累加 } { 计数 } END { print 总和/数量 }' 文件名",
            hints: ["每处理一行都要累加第二列并计数。", "可以用两个动作块分别累加和计数。", "输入：awk -F, '{ total += $2 } { count++ } END { print total/count }' crystals.csv"],
            xp: 70
        )
    ]

    static func shellLessons(for module: TrainingModule) -> [ShellLesson] {
        shellLessons.filter { $0.module == module }
    }

    static func lessonCount(for module: TrainingModule) -> Int {
        switch module {
        case .overview: vimLessons.count + shellLessons.count
        case .statistics: 0
        case .vim: vimLessons.count
        case .grep, .sed, .awk: shellLessons(for: module).count
        }
    }
}
