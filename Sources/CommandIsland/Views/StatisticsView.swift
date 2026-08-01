import SwiftUI

struct StatisticsView: View {
    let store: GameStore

    private var practicedRows: [(LessonMetric, LessonPerformance)] {
        Curriculum.lessonMetrics.compactMap { metric in
            store.performance(for: metric.id).map { (metric, $0) }
        }
        .sorted { lhs, rhs in
            (lhs.1.lastPracticedAt ?? .distantPast) > (rhs.1.lastPracticedAt ?? .distantPast)
        }
    }

    private var focusRows: [(LessonMetric, LessonPerformance)] {
        practicedRows
            .filter { needsFocus(metric: $0.0, performance: $0.1) }
            .sorted { focusScore(metric: $0.0, performance: $0.1) > focusScore(metric: $1.0, performance: $1.1) }
    }

    private var totalAttempts: Int {
        practicedRows.reduce(0) { $0 + $1.1.attempts }
    }

    private var totalSuccesses: Int {
        practicedRows.reduce(0) { $0 + $1.1.successes }
    }

    private var overallSuccessRate: Int {
        guard totalAttempts > 0 else { return 0 }
        return Int((Double(totalSuccesses) / Double(totalAttempts) * 100).rounded())
    }

    private var overallAverage: Int? {
        let successful = practicedRows.filter { $0.1.successes > 0 }
        let seconds = successful.reduce(0) { $0 + $1.1.successfulSeconds }
        let count = successful.reduce(0) { $0 + $1.1.successes }
        return count > 0 ? Int((Double(seconds) / Double(count)).rounded()) : nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                summaryCards
                focusSection
                recordsSection
            }
            .padding(28)
            .frame(maxWidth: 1_080)
            .frame(maxWidth: .infinity)
        }
        .background {
            LinearGradient(
                colors: [.pink.opacity(0.09), .clear, .indigo.opacity(0.06)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        }
        .navigationTitle("训练报告")
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("训练报告")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                Text("每次成功、失败和超时都会留下记录，帮助你决定下一步练什么。")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Label("\(practicedRows.count) 个命令有数据", systemImage: "chart.bar.doc.horizontal")
                .font(.callout.weight(.semibold))
                .foregroundStyle(.pink)
        }
    }

    private var summaryCards: some View {
        HStack(spacing: 14) {
            SummaryMetricCard(
                title: "总尝试",
                value: "\(totalAttempts)",
                subtitle: "包含失败和超时",
                systemImage: "keyboard",
                tint: .cyan
            )
            SummaryMetricCard(
                title: "成功率",
                value: totalAttempts == 0 ? "—" : "\(overallSuccessRate)%",
                subtitle: "\(totalSuccesses) 次成功",
                systemImage: "checkmark.seal.fill",
                tint: .mint
            )
            SummaryMetricCard(
                title: "平均耗时",
                value: overallAverage.map { "\($0)s" } ?? "—",
                subtitle: "仅统计成功挑战",
                systemImage: "timer",
                tint: .orange
            )
            SummaryMetricCard(
                title: "重点练",
                value: "\(focusRows.count)",
                subtitle: "自动识别薄弱命令",
                systemImage: "scope",
                tint: .pink
            )
        }
    }

    private var focusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("需要重点练", systemImage: "scope")
                    .font(.title3.bold())
                Spacer()
                Text("成功率低于 75%、出现超时，或平均耗时超过时限 70%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if focusRows.isEmpty {
                HStack(spacing: 14) {
                    Image(systemName: practicedRows.isEmpty ? "chart.line.uptrend.xyaxis" : "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(practicedRows.isEmpty ? Color.secondary : Color.mint)
                    Text(practicedRows.isEmpty
                         ? "先完成几次挑战，这里会根据真实数据生成重点练习清单。"
                         : "目前没有明显薄弱项，继续保持。")
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(18)
                .islandCard()
            } else {
                ForEach(focusRows.prefix(5), id: \.0.id) { metric, performance in
                    FocusPracticeRow(metric: metric, performance: performance) {
                        store.requestPractice(lessonID: metric.id, module: metric.module)
                    }
                }
            }
        }
    }

    private var recordsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("命令明细", systemImage: "list.bullet.rectangle")
                .font(.title3.bold())

            if practicedRows.isEmpty {
                Text("暂无训练记录。倒计时开始后完成或超时，数据会自动出现在这里。")
                    .foregroundStyle(.secondary)
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .islandCard()
            } else {
                VStack(spacing: 0) {
                    HStack {
                        Text("命令").frame(maxWidth: .infinity, alignment: .leading)
                        Text("尝试").frame(width: 58)
                        Text("成功率").frame(width: 72)
                        Text("平均").frame(width: 66)
                        Text("最佳").frame(width: 66)
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)

                    Divider()

                    ForEach(Array(practicedRows.enumerated()), id: \.element.0.id) { index, row in
                        PerformanceRow(metric: row.0, performance: row.1)
                        if index < practicedRows.count - 1 {
                            Divider().padding(.leading, 16)
                        }
                    }
                }
                .islandCard()
            }
        }
    }

    private func needsFocus(metric: LessonMetric, performance: LessonPerformance) -> Bool {
        guard performance.attempts > 0 else { return false }
        let isSlow = (performance.averageSeconds ?? 0) > Int(Double(metric.challengeSeconds) * 0.7)
        return performance.successRate < 0.75 || performance.timeouts > 0 || isSlow
    }

    private func focusScore(metric: LessonMetric, performance: LessonPerformance) -> Double {
        let failureWeight = 1 - performance.successRate
        let timeoutWeight = Double(performance.timeouts) * 0.35
        let speedWeight = Double(performance.averageSeconds ?? 0) / Double(metric.challengeSeconds)
        return failureWeight + timeoutWeight + speedWeight
    }
}

private struct SummaryMetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.system(size: 27, weight: .bold, design: .rounded))
                .monospacedDigit()
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .islandCard()
    }
}

private struct FocusPracticeRow: View {
    let metric: LessonMetric
    let performance: LessonPerformance
    let action: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Text(metric.command)
                .font(.title3.monospaced().bold())
                .foregroundStyle(metric.module.tint)
                .frame(width: 82, alignment: .leading)

            VStack(alignment: .leading, spacing: 3) {
                Text(metric.commandName)
                    .font(.headline)
                Text("\(performance.attempts) 次尝试 · \(Int((performance.successRate * 100).rounded()))% 成功 · 平均 \(performance.averageSeconds.map { "\($0) 秒" } ?? "暂无")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if performance.timeouts > 0 {
                Label("\(performance.timeouts) 次超时", systemImage: "hourglass")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.red)
            }

            Button("去练习", action: action)
                .buttonStyle(.borderedProminent)
                .tint(metric.module.tint)
        }
        .padding(15)
        .islandCard()
    }
}

private struct PerformanceRow: View {
    let metric: LessonMetric
    let performance: LessonPerformance

    var body: some View {
        HStack {
            HStack(spacing: 10) {
                Text(metric.command)
                    .font(.callout.monospaced().bold())
                    .foregroundStyle(metric.module.tint)
                    .frame(width: 70, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(metric.commandName)
                    Text(metric.module.shortTitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text("\(performance.attempts)").frame(width: 58)
            Text("\(Int((performance.successRate * 100).rounded()))%").frame(width: 72)
            Text(performance.averageSeconds.map { "\($0)s" } ?? "—").frame(width: 66)
            Text(performance.bestSeconds.map { "\($0)s" } ?? "—").frame(width: 66)
        }
        .font(.callout.monospacedDigit())
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
