import SwiftUI

struct VimTrainingView: View {
    let store: GameStore

    @State private var lessonIndex = 0
    @State private var engine: VimMotionEngine
    @State private var keyHistory: [String] = []
    @State private var revealedHints = 0
    @State private var completed = false
    @State private var showCelebration = false
    @State private var earnedXP = 0
    @State private var countdown: ChallengeCountdown
    @State private var timerEnabled = true
    @State private var showTimeUp = false
    @State private var attemptStartedAt: Date?
    @State private var attemptRecorded = false
    @State private var feedback = "点击训练区，然后使用 Vim 普通模式按键。"
    @FocusState private var terminalFocused: Bool

    init(store: GameStore) {
        self.store = store
        let lesson = Curriculum.vimLessons[0]
        _engine = State(initialValue: VimMotionEngine(lines: lesson.lines, cursor: lesson.start))
        _countdown = State(initialValue: ChallengeCountdown(seconds: lesson.challengeSeconds))
    }

    private var lesson: VimLesson {
        Curriculum.vimLessons[lessonIndex]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                HStack(alignment: .top, spacing: 18) {
                    missionCard
                    hintCard
                        .frame(width: 360)
                }

                vimCanvas
                feedbackBar

                HStack(alignment: .top, spacing: 18) {
                    commandLegend
                        .frame(width: 330)
                    lessonNavigator
                }
            }
            .padding(24)
        }
        .background {
            LinearGradient(
                colors: [.mint.opacity(0.09), .clear],
                startPoint: .topLeading,
                endPoint: .center
            )
            .ignoresSafeArea()
        }
        .navigationTitle("Vim · 光标灯塔")
        .onAppear {
            applyRequestedLesson()
            terminalFocused = true
        }
        .onChange(of: countdown.didExpire) { _, didExpire in
            guard didExpire, !completed else { return }
            recordAttemptIfNeeded(succeeded: false, timedOut: true)
            terminalFocused = false
            withAnimation(.easeOut(duration: 0.18)) {
                showTimeUp = true
            }
        }
        .overlay {
            ZStack {
                if showCelebration {
                    MissionCompleteOverlay(
                        title: earnedXP > 0 ? "任务完成" : "复习完成",
                        subtitle: completionSubtitle,
                        xp: earnedXP,
                        totalXP: store.totalXP,
                        accent: .mint,
                        primaryTitle: lessonIndex == Curriculum.vimLessons.count - 1 ? "回到第一关" : "继续下一关",
                        primaryAction: {
                            showCelebration = false
                            advanceLesson()
                        },
                        secondaryTitle: "留在本关",
                        secondaryAction: {
                            withAnimation(.easeOut(duration: 0.2)) {
                                showCelebration = false
                            }
                        }
                    )
                    .transition(.opacity)
                    .zIndex(10)
                }

                if showTimeUp {
                    TimeUpOverlay(
                        accent: .mint,
                        retryAction: retryTimedChallenge,
                        untimedAction: continueWithoutTimer
                    )
                    .transition(.opacity)
                    .zIndex(11)
                }
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("光标灯塔")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text("普通模式 · 移动与编辑训练")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            ChallengeCountdownBadge(
                countdown: countdown,
                enabled: timerEnabled,
                accent: .mint,
                onEnable: enableTimer
            )
            XPBadge(xp: lesson.xp)
        }
    }

    private var missionCard: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: completed ? "checkmark.seal.fill" : "scope")
                .font(.title2)
                .foregroundStyle(completed ? .mint : .cyan)

            VStack(alignment: .leading, spacing: 6) {
                Text("任务 \(lessonIndex + 1) · \(lesson.title)")
                    .font(.headline)
                Text(lesson.mission)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("目标：\(lesson.commandName)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.mint)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.mint.opacity(0.1), in: Capsule())
        }
        .padding(18)
        .islandCard()
    }

    private var vimCanvas: some View {
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: 6) {
                    Circle().fill(.red.opacity(0.8)).frame(width: 10, height: 10)
                    Circle().fill(.yellow.opacity(0.8)).frame(width: 10, height: 10)
                    Circle().fill(.green.opacity(0.8)).frame(width: 10, height: 10)
                }

                Spacer()

                Text("-- 普通模式 --")
                    .font(.caption.monospaced().weight(.bold))
                    .foregroundStyle(.mint)

                Spacer()

                Image(systemName: terminalFocused ? "keyboard.fill" : "keyboard")
                    .foregroundStyle(terminalFocused ? .cyan : .secondary)
            }
            .padding(.horizontal, 14)
            .frame(height: 42)
            .background(Color.white.opacity(0.05))

            VStack(alignment: .leading, spacing: 5) {
                ForEach(Array(engine.lines.enumerated()), id: \.offset) { row, line in
                    HStack(spacing: 12) {
                        Text(String(format: "%2d", row + 1))
                            .foregroundStyle(.white.opacity(0.25))
                            .frame(width: 26, alignment: .trailing)

                        HStack(spacing: 0) {
                            let characters = Array(line.isEmpty ? " " : line)
                            ForEach(Array(characters.enumerated()), id: \.offset) { column, character in
                                Text(String(character))
                                    .foregroundStyle(
                                        engine.cursor == CursorPosition(row: row, column: column)
                                            ? Color(red: 0.02, green: 0.11, blue: 0.16)
                                            : .white.opacity(0.92)
                                    )
                                    .frame(width: 9.2)
                                    .background {
                                        if engine.cursor == CursorPosition(row: row, column: column) {
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(completed ? Color.mint : Color.cyan)
                                        }
                                    }
                            }
                        }
                    }
                }

                Spacer(minLength: 12)

                HStack(spacing: 6) {
                    Text(":")
                        .foregroundStyle(.mint)
                    Text(engine.pendingDescription ?? feedback)
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(1)
                }
            }
            .font(.system(size: 15, design: .monospaced))
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 300, alignment: .topLeading)
            .background(Color(red: 0.025, green: 0.075, blue: 0.11))
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(terminalFocused ? .cyan.opacity(0.45) : .white.opacity(0.08), lineWidth: 1)
        }
        .contentShape(Rectangle())
        .focusable()
        .focused($terminalFocused)
        .onTapGesture { terminalFocused = true }
        .onKeyPress(phases: .down) { press in
            handleKey(press.characters)
        }
    }

    private var feedbackBar: some View {
        HStack {
            Image(systemName: completed ? "party.popper.fill" : "lightbulb.min")
                .foregroundStyle(completed ? .yellow : .secondary)
            Text(feedback)
                .foregroundStyle(completed ? .primary : .secondary)
            Spacer()
            Button("重置") { resetLesson() }
                .buttonStyle(.borderless)
            if completed {
                Button(lessonIndex == Curriculum.vimLessons.count - 1 ? "回到第一关" : "下一关") {
                    advanceLesson()
                }
                .buttonStyle(.borderedProminent)
                .tint(.mint)
            }
        }
        .padding(.horizontal, 4)
    }

    private var lessonNavigator: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("任务航线")
                    .font(.headline)
                Spacer()
                Text("\(lessonIndex + 1)/\(Curriculum.vimLessons.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 175), spacing: 8)],
                alignment: .leading,
                spacing: 8
            ) {
                ForEach(Array(Curriculum.vimLessons.enumerated()), id: \.element.id) { index, item in
                    Button {
                        selectLesson(index)
                    } label: {
                        HStack(spacing: 9) {
                            Image(systemName: store.isCompleted(item.id) ? "checkmark.circle.fill" : "\(index + 1).circle")
                                .foregroundStyle(store.isCompleted(item.id) ? .mint : .secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .lineLimit(1)
                                Text(item.command)
                                    .font(.caption.monospaced().bold())
                                    .foregroundStyle(.mint)
                            }
                            Spacer(minLength: 0)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(8)
                    .background(
                        index == lessonIndex ? Color.mint.opacity(0.1) : .clear,
                        in: RoundedRectangle(cornerRadius: 8)
                    )
                }
            }
        }
        .padding(16)
        .islandCard()
    }

    private var hintCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("终端精灵", systemImage: "wand.and.stars")
                    .font(.headline)
                Spacer()
                Text("\(revealedHints)/\(lesson.hints.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if revealedHints == 0 {
                Text("卡住时逐层获取提示，不会直接替你完成。")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(lesson.hints.prefix(revealedHints).enumerated()), id: \.offset) { index, hint in
                    HStack(alignment: .top, spacing: 8) {
                        Text("\(index + 1)")
                            .font(.caption.bold())
                            .foregroundStyle(.cyan)
                            .frame(width: 18, height: 18)
                            .background(.cyan.opacity(0.12), in: Circle())
                        Text(hint)
                            .font(.callout)
                    }
                }
            }

            Button(revealedHints == 0 ? "给我一点提示" : "再提示一点") {
                revealedHints = min(revealedHints + 1, lesson.hints.count)
            }
            .disabled(revealedHints >= lesson.hints.count)
        }
        .padding(16)
        .islandCard()
    }

    private var commandLegend: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("已解锁按键")
                .font(.headline)
            commandRow("h←  j↓  k↑  l→", "基础移动")
            commandRow("0  ^  $", "行内跳跃")
            commandRow("gg  G", "文件跳跃")
            commandRow("w  b  e", "单词跳跃")
            commandRow("x  dd  D  dw", "删除编辑")
            commandRow("yy  p  u", "复制与撤销")

            if !keyHistory.isEmpty {
                Divider()
                Text("最近输入")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(keyHistory.suffix(12).joined())
                    .font(.title3.monospaced().bold())
                    .foregroundStyle(.cyan)
            }
        }
        .padding(16)
        .islandCard()
    }

    private func commandRow(_ keys: String, _ description: String) -> some View {
        HStack {
            Text(keys)
                .font(.callout.monospaced().bold())
                .foregroundStyle(.mint)
            Spacer()
            Text(description)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func handleKey(_ characters: String) -> KeyPress.Result {
        guard !completed,
              characters.count == 1,
              let character = characters.first,
              "0123456789ghjklG$^wbexdDypu".contains(character)
        else {
            return .ignored
        }

        if attemptStartedAt == nil {
            attemptStartedAt = Date()
        }
        if timerEnabled {
            countdown.startIfNeeded()
        }
        keyHistory.append(characters)
        let previousCursor = engine.cursor
        engine.handle(characters)

        if lesson.isSatisfied(by: engine) {
            completed = true
            feedback = "任务完成！\(lesson.command) 已加入你的技能记忆。"
            recordAttemptIfNeeded(succeeded: true, timedOut: false)
            let isFirstCompletion = store.complete(lessonID: lesson.id, xp: lesson.xp)
            earnedXP = isFirstCompletion ? lesson.xp : 0
            countdown.finish()
            terminalFocused = false
            withAnimation(.easeOut(duration: 0.18)) {
                showCelebration = true
            }
        } else if engine.cursor == previousCursor,
                  let directionFeedback = stationaryDirectionFeedback(for: character) {
            feedback = directionFeedback
        } else if keyHistory.count >= 8, Set(keyHistory.suffix(8)).isSubset(of: ["h", "j", "k", "l"]) {
            feedback = "你正在用基础移动靠近目标。试试一个可以直接跳跃的命令。"
        } else {
            feedback = "光标：第 \(engine.cursor.row + 1) 行，第 \(engine.cursor.column + 1) 列"
        }
        return .handled
    }

    private func stationaryDirectionFeedback(for character: Character) -> String? {
        let directions: [Character: String] = [
            "h": "向左",
            "j": "向下",
            "k": "向上",
            "l": "向右"
        ]
        guard let pressedDirection = directions[character] else { return nil }

        if lesson.command.count == 1,
           let expected = lesson.command.first,
           let expectedDirection = directions[expected],
           expected != character {
            return "\(character) 是\(pressedDirection)；本关要\(expectedDirection)，请按 \(lesson.command)。"
        }
        return "\(character) 是\(pressedDirection)，但这个方向已经到边界了。"
    }

    private func resetLesson() {
        engine.reset(lines: lesson.lines, cursor: lesson.start)
        keyHistory = []
        revealedHints = 0
        completed = false
        showCelebration = false
        showTimeUp = false
        earnedXP = 0
        attemptStartedAt = nil
        attemptRecorded = false
        countdown.reset(seconds: lesson.challengeSeconds)
        feedback = "训练已重置。点击训练区后继续。"
        terminalFocused = true
    }

    private func advanceLesson() {
        let next = lessonIndex == Curriculum.vimLessons.count - 1 ? 0 : lessonIndex + 1
        selectLesson(next)
    }

    private func selectLesson(_ index: Int) {
        lessonIndex = index
        resetLesson()
    }

    private var completionSubtitle: String {
        if timerEnabled, countdown.hasStarted {
            return "\(lesson.command) · \(lesson.commandName) · 剩余 \(countdown.remaining) 秒"
        }
        return "\(lesson.command) · \(lesson.commandName) 已加入技能记忆"
    }

    private func retryTimedChallenge() {
        timerEnabled = true
        showTimeUp = false
        resetLesson()
    }

    private func continueWithoutTimer() {
        timerEnabled = false
        showTimeUp = false
        resetLesson()
    }

    private func enableTimer() {
        timerEnabled = true
        countdown.reset(seconds: lesson.challengeSeconds)
        terminalFocused = true
    }

    private func recordAttemptIfNeeded(succeeded: Bool, timedOut: Bool) {
        guard !attemptRecorded else { return }
        let seconds: Int
        if let attemptStartedAt {
            seconds = max(Int(Date().timeIntervalSince(attemptStartedAt).rounded(.up)), 1)
        } else {
            seconds = countdown.elapsed
        }
        store.recordAttempt(
            lessonID: lesson.id,
            seconds: seconds,
            succeeded: succeeded,
            timedOut: timedOut
        )
        attemptRecorded = true
    }

    private func applyRequestedLesson() {
        guard let lessonID = store.requestedLessonID,
              let index = Curriculum.vimLessons.firstIndex(where: { $0.id == lessonID })
        else { return }
        lessonIndex = index
        resetLesson()
        store.consumeRequestedLessonID()
    }
}
