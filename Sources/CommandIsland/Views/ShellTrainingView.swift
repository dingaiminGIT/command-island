import SwiftUI

struct ShellTrainingView: View {
    let store: GameStore
    let module: TrainingModule

    @State private var lessonIndex = 0
    @State private var command = ""
    @State private var output = ""
    @State private var errorOutput = ""
    @State private var explanation = "输入命令后按回车，训练场会检查结果。"
    @State private var revealedHints = 0
    @State private var isRunning = false
    @State private var passed = false
    @State private var showCelebration = false
    @State private var earnedXP = 0
    @State private var countdown: ChallengeCountdown
    @State private var timerEnabled = true
    @State private var showTimeUp = false
    @State private var attemptStartedAt: Date?
    @State private var timeoutRecorded = false
    @FocusState private var commandFocused: Bool

    private let runner = ShellCommandRunner()

    init(store: GameStore, module: TrainingModule) {
        self.store = store
        self.module = module
        let lesson = Curriculum.shellLessons(for: module)[0]
        _countdown = State(initialValue: ChallengeCountdown(seconds: lesson.challengeSeconds))
    }

    private var lessons: [ShellLesson] {
        Curriculum.shellLessons(for: module)
    }

    private var lesson: ShellLesson {
        lessons[lessonIndex]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                HStack(alignment: .top, spacing: 18) {
                    VStack(spacing: 14) {
                        missionCard
                        filePreview
                        terminal
                        resultBar
                    }

                    VStack(spacing: 14) {
                        lessonNavigator
                        safetyCard
                        hintCard
                    }
                    .frame(width: 290)
                }
            }
            .padding(24)
        }
        .background {
            LinearGradient(
                colors: [module.tint.opacity(0.10), .clear],
                startPoint: .topLeading,
                endPoint: .center
            )
            .ignoresSafeArea()
        }
        .navigationTitle("\(module.shortTitle) · \(module.title)")
        .onAppear {
            applyRequestedLesson()
            commandFocused = true
        }
        .onChange(of: command) { oldValue, newValue in
            if timerEnabled, oldValue.isEmpty, !newValue.isEmpty, !passed {
                countdown.startIfNeeded()
            }
            if oldValue.isEmpty, !newValue.isEmpty, attemptStartedAt == nil, !passed {
                attemptStartedAt = Date()
            }
        }
        .onChange(of: countdown.didExpire) { _, didExpire in
            guard didExpire, !passed else { return }
            if !timeoutRecorded {
                store.recordAttempt(
                    lessonID: lesson.id,
                    seconds: elapsedSeconds,
                    succeeded: false,
                    timedOut: true
                )
                timeoutRecorded = true
            }
            commandFocused = false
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
                        accent: module.tint,
                        primaryTitle: lessonIndex == lessons.count - 1 ? "完成本岛训练" : "继续下一关",
                        primaryAction: {
                            showCelebration = false
                            if lessonIndex == lessons.count - 1 {
                                store.selection = .overview
                            } else {
                                selectLesson(lessonIndex + 1)
                            }
                        },
                        secondaryTitle: "查看运行结果",
                        secondaryAction: {
                            withAnimation(.easeOut(duration: 0.2)) {
                                showCelebration = false
                            }
                            commandFocused = true
                        }
                    )
                    .transition(.opacity)
                    .zIndex(10)
                }

                if showTimeUp {
                    TimeUpOverlay(
                        accent: module.tint,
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
                Text(module.title)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text("\(module.subtitle) · \(lessonIndex + 1)/\(lessons.count)")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            ChallengeCountdownBadge(
                countdown: countdown,
                enabled: timerEnabled,
                accent: module.tint,
                onEnable: enableTimer
            )
            XPBadge(xp: lesson.xp)
        }
    }

    private var missionCard: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: passed ? "checkmark.seal.fill" : module.systemImage)
                .font(.title2)
                .foregroundStyle(passed ? .mint : module.tint)
            VStack(alignment: .leading, spacing: 6) {
                Text("任务 \(lessonIndex + 1) · \(lesson.title)")
                    .font(.headline)
                Text(lesson.mission)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(18)
        .islandCard()
    }

    private var filePreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("任务文件", systemImage: "doc.text")
                .font(.headline)

            ForEach(lesson.files.keys.sorted(), id: \.self) { filename in
                VStack(alignment: .leading, spacing: 8) {
                    Text(filename)
                        .font(.caption.monospaced().bold())
                        .foregroundStyle(module.tint)
                    Text(lesson.files[filename] ?? "")
                        .font(.system(.body, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(.black.opacity(0.16), in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(18)
        .islandCard()
    }

    private var terminal: some View {
        VStack(spacing: 0) {
            HStack {
                Text("安全训练场")
                    .font(.caption.monospaced().bold())
                    .foregroundStyle(.white.opacity(0.55))
                Spacer()
                Label("离线沙盒", systemImage: "lock.shield.fill")
                    .font(.caption)
                    .foregroundStyle(.mint)
            }
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(.white.opacity(0.05))

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Text("$")
                        .foregroundStyle(.mint)
                    TextField("在这里输入 \(module.shortTitle) 命令", text: $command)
                        .textFieldStyle(.plain)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.white)
                        .focused($commandFocused)
                        .onSubmit(runCommand)
                    if isRunning {
                        ProgressView()
                            .controlSize(.small)
                    }
                }

                if !output.isEmpty {
                    Divider().overlay(.white.opacity(0.12))
                    Text(output)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.9))
                        .textSelection(.enabled)
                }

                if !errorOutput.isEmpty {
                    Text(errorOutput)
                        .font(.system(.callout, design: .monospaced))
                        .foregroundStyle(.red.opacity(0.9))
                        .textSelection(.enabled)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 180, alignment: .topLeading)
            .background(Color(red: 0.025, green: 0.075, blue: 0.11))
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(commandFocused ? module.tint.opacity(0.5) : .white.opacity(0.08), lineWidth: 1)
        }
    }

    private var resultBar: some View {
        HStack {
            Image(systemName: passed ? "party.popper.fill" : "info.circle")
                .foregroundStyle(passed ? .yellow : .secondary)
            Text(explanation)
                .foregroundStyle(passed ? .primary : .secondary)
            Spacer()
            Button("清空", action: resetAttempt)
            .buttonStyle(.borderless)
            Button("运行") { runCommand() }
                .buttonStyle(.borderedProminent)
                .tint(module.tint)
                .disabled(command.isEmpty || isRunning)
        }
        .padding(.horizontal, 4)
    }

    private var lessonNavigator: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("任务航线")
                    .font(.headline)
                Spacer()
                Text("\(lessonIndex + 1)/\(lessons.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            ForEach(Array(lessons.enumerated()), id: \.element.id) { index, item in
                Button {
                    selectLesson(index)
                } label: {
                    HStack(spacing: 9) {
                        Image(systemName: store.isCompleted(item.id) ? "checkmark.circle.fill" : "\(index + 1).circle")
                            .foregroundStyle(store.isCompleted(item.id) ? .mint : .secondary)
                        Text(item.title)
                            .lineLimit(1)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(8)
                .background(
                    index == lessonIndex ? module.tint.opacity(0.11) : .clear,
                    in: RoundedRectangle(cornerRadius: 8)
                )
            }
        }
        .padding(16)
        .islandCard()
    }

    private var safetyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("不会碰你的文件", systemImage: "lock.shield")
                .font(.headline)
            Text("每次运行都会创建临时任务目录，禁止网络访问和目录外写入；完成后自动清理。")
                .font(.callout)
                .foregroundStyle(.secondary)
            Divider()
            Text("当前允许")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("grep · sed · awk · sort · uniq · head · tail · wc · cat")
                .font(.caption.monospaced())
                .foregroundStyle(.mint)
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
                Text("先试着观察文件，卡住后再逐层获取提示。")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(lesson.hints.prefix(revealedHints).enumerated()), id: \.offset) { index, hint in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("提示 \(index + 1)")
                            .font(.caption.bold())
                            .foregroundStyle(module.tint)
                        Text(hint)
                            .font(.callout)
                            .textSelection(.enabled)
                    }
                }
            }

            Button(revealedHints == 0 ? "给我一点提示" : "再提示一点") {
                revealedHints = min(revealedHints + 1, lesson.hints.count)
            }
            .disabled(revealedHints >= lesson.hints.count)

            Divider()

            Text("命令形状")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(lesson.exampleShape)
                .font(.caption.monospaced())
                .foregroundStyle(.mint)
                .textSelection(.enabled)
        }
        .padding(16)
        .islandCard()
    }

    private func runCommand() {
        guard !isRunning else { return }
        if attemptStartedAt == nil {
            attemptStartedAt = Date()
        }
        if timerEnabled {
            countdown.startIfNeeded()
        }
        isRunning = true
        output = ""
        errorOutput = ""
        explanation = "正在运行…"

        Task {
            let result = await runner.run(command: command, lesson: lesson)
            output = result.output
            errorOutput = result.error
            let completedInTime = result.passed && !(timerEnabled && countdown.didExpire)
            passed = completedInTime
            explanation = result.explanation
            isRunning = false
            if result.passed, !completedInTime {
                explanation = "命令结果正确，但倒计时已经结束。立即重试，争取在时限内完成。"
            }
            if completedInTime {
                store.recordAttempt(
                    lessonID: lesson.id,
                    seconds: elapsedSeconds,
                    succeeded: true
                )
                let isFirstCompletion = store.complete(lessonID: lesson.id, xp: lesson.xp)
                earnedXP = isFirstCompletion ? lesson.xp : 0
                countdown.finish()
                commandFocused = false
                withAnimation(.easeOut(duration: 0.18)) {
                    showCelebration = true
                }
            }
            if !completedInTime, !countdown.didExpire {
                store.recordAttempt(
                    lessonID: lesson.id,
                    seconds: elapsedSeconds,
                    succeeded: false
                )
                commandFocused = true
            }
        }
    }

    private var completionSubtitle: String {
        if timerEnabled, countdown.hasStarted {
            return "\(lesson.title) · 剩余 \(countdown.remaining) 秒"
        }
        return "\(lesson.title) · 岛屿信号已恢复"
    }

    private func resetAttempt() {
        command = ""
        output = ""
        errorOutput = ""
        passed = false
        showCelebration = false
        showTimeUp = false
        earnedXP = 0
        attemptStartedAt = nil
        timeoutRecorded = false
        countdown.reset(seconds: lesson.challengeSeconds)
        explanation = "输入命令后按回车，训练场会检查结果。"
        commandFocused = true
    }

    private func retryTimedChallenge() {
        timerEnabled = true
        resetAttempt()
    }

    private func continueWithoutTimer() {
        timerEnabled = false
        resetAttempt()
    }

    private func enableTimer() {
        timerEnabled = true
        countdown.reset(seconds: lesson.challengeSeconds)
        commandFocused = true
    }

    private func selectLesson(_ index: Int) {
        lessonIndex = index
        resetAttempt()
    }

    private var elapsedSeconds: Int {
        if let attemptStartedAt {
            return max(Int(Date().timeIntervalSince(attemptStartedAt).rounded(.up)), 1)
        }
        return max(countdown.elapsed, 1)
    }

    private func applyRequestedLesson() {
        guard let lessonID = store.requestedLessonID,
              let index = lessons.firstIndex(where: { $0.id == lessonID })
        else { return }
        lessonIndex = index
        resetAttempt()
        store.consumeRequestedLessonID()
    }
}
