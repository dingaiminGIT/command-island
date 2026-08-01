import Foundation

struct VimMotionEngine: Sendable {
    private(set) var lines: [String]
    private(set) var cursor: CursorPosition
    private(set) var pendingDescription: String?
    private var pendingG = false
    private var pendingD = false
    private var pendingY = false
    private var countBuffer = ""
    private var yankedLine: String?
    private var undoLines: [String]?
    private var undoCursor: CursorPosition?

    init(lines: [String], cursor: CursorPosition) {
        self.lines = lines.isEmpty ? [""] : lines
        self.cursor = cursor
        clampCursor()
    }

    mutating func handle(_ input: String) {
        guard input.count == 1, let character = input.first else { return }
        pendingDescription = nil

        if character.isNumber {
            if character == "0", countBuffer.isEmpty {
                pendingG = false
                pendingD = false
                pendingY = false
                cursor.column = 0
            } else {
                countBuffer.append(character)
                pendingDescription = "已输入次数 \(countBuffer)，等待移动命令"
            }
            return
        }

        let count = max(Int(countBuffer) ?? 1, 1)

        if pendingG {
            pendingG = false
            if character == "g" {
                let targetRow = countBuffer.isEmpty ? 0 : count - 1
                moveToLine(targetRow)
            } else {
                pendingDescription = "g 后面不是 g，组合已取消"
            }
            countBuffer = ""
            return
        }

        if pendingD {
            pendingD = false
            switch character {
            case "d":
                deleteCurrentLine()
            case "w":
                deleteWord()
            default:
                pendingDescription = "d 后面暂不支持 \(character)，组合已取消"
            }
            countBuffer = ""
            return
        }

        if pendingY {
            pendingY = false
            if character == "y" {
                yankedLine = lines[cursor.row]
                pendingDescription = "当前行已复制，按 p 在下方粘贴"
            } else {
                pendingDescription = "y 后面不是 y，组合已取消"
            }
            countBuffer = ""
            return
        }

        switch character {
        case "g":
            pendingG = true
            pendingDescription = "已输入 g，再按一次 g 前往文件开头"
        case "G":
            let targetRow = countBuffer.isEmpty ? lines.count - 1 : count - 1
            moveToLine(targetRow)
            countBuffer = ""
        case "$":
            cursor.column = max(characterCount(at: cursor.row) - 1, 0)
            countBuffer = ""
        case "^":
            cursor.column = firstNonWhitespaceColumn(in: lines[cursor.row])
            countBuffer = ""
        case "w":
            moveToNextWord(count: count)
            countBuffer = ""
        case "b":
            moveToPreviousWord(count: count)
            countBuffer = ""
        case "e":
            moveToWordEnd(count: count)
            countBuffer = ""
        case "h":
            cursor.column = max(cursor.column - count, 0)
            countBuffer = ""
        case "l":
            cursor.column = min(cursor.column + count, max(characterCount(at: cursor.row) - 1, 0))
            countBuffer = ""
        case "j":
            cursor.row = min(cursor.row + count, lines.count - 1)
            clampColumn()
            countBuffer = ""
        case "k":
            cursor.row = max(cursor.row - count, 0)
            clampColumn()
            countBuffer = ""
        case "x":
            deleteCharacter()
            countBuffer = ""
        case "d":
            pendingD = true
            pendingDescription = "已输入 d，等待范围命令"
        case "D":
            deleteToLineEnd()
            countBuffer = ""
        case "y":
            pendingY = true
            pendingDescription = "已输入 y，再按一次 y 复制整行"
        case "p":
            pasteBelow()
            countBuffer = ""
        case "u":
            undo()
            countBuffer = ""
        default:
            countBuffer = ""
            pendingDescription = "这个训练暂不处理 \(character)"
        }
    }

    mutating func reset(lines: [String], cursor: CursorPosition) {
        self.lines = lines.isEmpty ? [""] : lines
        self.cursor = cursor
        pendingG = false
        pendingD = false
        pendingY = false
        countBuffer = ""
        pendingDescription = nil
        yankedLine = nil
        undoLines = nil
        undoCursor = nil
        clampCursor()
    }

    private mutating func moveToNextWord(count: Int) {
        for _ in 0..<count {
            let characters = Array(lines[cursor.row])
            var index = min(cursor.column + 1, characters.count)
            while index < characters.count, !characters[index].isWhitespace {
                index += 1
            }
            while index < characters.count, characters[index].isWhitespace {
                index += 1
            }
            cursor.column = min(index, max(characters.count - 1, 0))
        }
    }

    private mutating func moveToPreviousWord(count: Int) {
        for _ in 0..<count {
            let characters = Array(lines[cursor.row])
            guard !characters.isEmpty else { return }
            var index = max(cursor.column - 1, 0)
            while index > 0, characters[index].isWhitespace {
                index -= 1
            }
            while index > 0, !characters[index - 1].isWhitespace {
                index -= 1
            }
            cursor.column = index
        }
    }

    private mutating func moveToWordEnd(count: Int) {
        for _ in 0..<count {
            let characters = Array(lines[cursor.row])
            guard !characters.isEmpty else { return }
            var index = cursor.column
            while index < characters.count, characters[index].isWhitespace {
                index += 1
            }
            while index + 1 < characters.count, !characters[index + 1].isWhitespace {
                index += 1
            }
            cursor.column = min(index, characters.count - 1)
        }
    }

    private mutating func deleteCharacter() {
        var characters = Array(lines[cursor.row])
        guard !characters.isEmpty else { return }
        saveUndo()
        characters.remove(at: min(cursor.column, characters.count - 1))
        lines[cursor.row] = String(characters)
        clampColumn()
    }

    private mutating func deleteCurrentLine() {
        saveUndo()
        if lines.count == 1 {
            lines[0] = ""
            cursor = CursorPosition(row: 0, column: 0)
        } else {
            lines.remove(at: cursor.row)
            cursor.row = min(cursor.row, lines.count - 1)
            clampColumn()
        }
    }

    private mutating func deleteToLineEnd() {
        var characters = Array(lines[cursor.row])
        guard !characters.isEmpty else { return }
        saveUndo()
        let start = min(cursor.column, characters.count - 1)
        characters.removeSubrange(start..<characters.count)
        lines[cursor.row] = String(characters)
        clampColumn()
    }

    private mutating func deleteWord() {
        var characters = Array(lines[cursor.row])
        guard !characters.isEmpty else { return }
        saveUndo()
        let start = min(cursor.column, characters.count - 1)
        var end = start
        while end < characters.count, !characters[end].isWhitespace {
            end += 1
        }
        while end < characters.count, characters[end].isWhitespace {
            end += 1
        }
        characters.removeSubrange(start..<end)
        lines[cursor.row] = String(characters)
        clampColumn()
    }

    private mutating func pasteBelow() {
        guard let yankedLine else {
            pendingDescription = "剪贴板为空，先用 yy 复制一行"
            return
        }
        saveUndo()
        let insertionRow = min(cursor.row + 1, lines.count)
        lines.insert(yankedLine, at: insertionRow)
        cursor.row = insertionRow
        cursor.column = firstNonWhitespaceColumn(in: yankedLine)
    }

    private mutating func undo() {
        guard let undoLines, let undoCursor else {
            pendingDescription = "还没有可以撤销的编辑"
            return
        }
        lines = undoLines
        cursor = undoCursor
        self.undoLines = nil
        self.undoCursor = nil
        clampCursor()
    }

    private mutating func saveUndo() {
        undoLines = lines
        undoCursor = cursor
    }

    private mutating func moveToLine(_ row: Int) {
        cursor.row = min(max(row, 0), lines.count - 1)
        cursor.column = firstNonWhitespaceColumn(in: lines[cursor.row])
    }

    private mutating func clampCursor() {
        cursor.row = min(max(cursor.row, 0), lines.count - 1)
        clampColumn()
    }

    private mutating func clampColumn() {
        cursor.column = min(max(cursor.column, 0), max(characterCount(at: cursor.row) - 1, 0))
    }

    private func characterCount(at row: Int) -> Int {
        Array(lines[row]).count
    }

    private func firstNonWhitespaceColumn(in line: String) -> Int {
        Array(line).firstIndex(where: { !$0.isWhitespace }) ?? 0
    }
}
