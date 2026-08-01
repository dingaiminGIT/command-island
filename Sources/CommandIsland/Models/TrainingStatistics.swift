import Foundation

struct LessonPerformance: Codable, Identifiable, Sendable {
    let id: String
    var attempts = 0
    var successes = 0
    var timeouts = 0
    var successfulSeconds = 0
    var bestSeconds: Int?
    var lastSeconds: Int?
    var lastPracticedAt: Date?

    var averageSeconds: Int? {
        guard successes > 0 else { return nil }
        return Int((Double(successfulSeconds) / Double(successes)).rounded())
    }

    var successRate: Double {
        guard attempts > 0 else { return 0 }
        return Double(successes) / Double(attempts)
    }

    mutating func record(seconds: Int, succeeded: Bool, timedOut: Bool) {
        let safeSeconds = max(seconds, 1)
        attempts += 1
        lastSeconds = safeSeconds
        lastPracticedAt = Date()

        if succeeded {
            successes += 1
            successfulSeconds += safeSeconds
            bestSeconds = min(bestSeconds ?? safeSeconds, safeSeconds)
        } else if timedOut {
            timeouts += 1
        }
    }
}

struct LessonMetric: Identifiable, Sendable {
    let id: String
    let module: TrainingModule
    let command: String
    let commandName: String
    let challengeSeconds: Int
}

extension Curriculum {
    static var lessonMetrics: [LessonMetric] {
        let vim = vimLessons.map {
            LessonMetric(
                id: $0.id,
                module: .vim,
                command: $0.command,
                commandName: $0.commandName,
                challengeSeconds: $0.challengeSeconds
            )
        }
        let shell = shellLessons.map {
            LessonMetric(
                id: $0.id,
                module: $0.module,
                command: shellCommandName(for: $0),
                commandName: $0.title,
                challengeSeconds: $0.challengeSeconds
            )
        }
        return vim + shell
    }

    static func metric(for lessonID: String) -> LessonMetric? {
        lessonMetrics.first { $0.id == lessonID }
    }

    private static func shellCommandName(for lesson: ShellLesson) -> String {
        let trimmed = lesson.solution.trimmingCharacters(in: .whitespacesAndNewlines)
        let executable = trimmed.split(whereSeparator: \.isWhitespace).first.map(String.init)
        if trimmed.contains("|") {
            return "\(executable ?? lesson.module.shortTitle) | …"
        }
        return executable ?? lesson.module.shortTitle
    }
}
