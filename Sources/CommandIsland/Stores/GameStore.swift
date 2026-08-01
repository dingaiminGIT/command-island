import Foundation
import Observation

@MainActor
@Observable
final class GameStore {
    var selection: TrainingModule = .overview
    private(set) var totalXP: Int
    private(set) var completedLessonIDs: Set<String>
    private(set) var currentStreak: Int
    private(set) var performanceByLessonID: [String: LessonPerformance]
    private(set) var requestedLessonID: String?

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        totalXP = defaults.integer(forKey: "totalXP")
        currentStreak = max(defaults.integer(forKey: "currentStreak"), 1)
        completedLessonIDs = Set(defaults.stringArray(forKey: "completedLessonIDs") ?? [])
        if let data = defaults.data(forKey: "performanceByLessonID"),
           let decoded = try? JSONDecoder().decode([String: LessonPerformance].self, from: data) {
            performanceByLessonID = decoded
        } else {
            performanceByLessonID = [:]
        }
        requestedLessonID = nil
    }

    @discardableResult
    func complete(lessonID: String, xp: Int) -> Bool {
        let inserted = completedLessonIDs.insert(lessonID).inserted
        guard inserted else { return false }
        totalXP += xp
        persist()
        return true
    }

    func isCompleted(_ lessonID: String) -> Bool {
        completedLessonIDs.contains(lessonID)
    }

    func recordAttempt(
        lessonID: String,
        seconds: Int,
        succeeded: Bool,
        timedOut: Bool = false
    ) {
        var performance = performanceByLessonID[lessonID] ?? LessonPerformance(id: lessonID)
        performance.record(seconds: seconds, succeeded: succeeded, timedOut: timedOut)
        performanceByLessonID[lessonID] = performance
        persist()
    }

    func performance(for lessonID: String) -> LessonPerformance? {
        performanceByLessonID[lessonID]
    }

    func requestPractice(lessonID: String, module: TrainingModule) {
        requestedLessonID = lessonID
        selection = module
    }

    func consumeRequestedLessonID() {
        requestedLessonID = nil
    }

    func completedCount(for module: TrainingModule) -> Int {
        switch module {
        case .overview:
            return completedLessonIDs.count
        case .statistics:
            return 0
        case .vim:
            return Curriculum.vimLessons.filter { completedLessonIDs.contains($0.id) }.count
        case .grep, .sed, .awk:
            return Curriculum.shellLessons(for: module)
                .filter { completedLessonIDs.contains($0.id) }
                .count
        }
    }

    func progress(for module: TrainingModule) -> Double {
        let total = Curriculum.lessonCount(for: module)
        guard total > 0 else { return 0 }
        return Double(completedCount(for: module)) / Double(total)
    }

    private func persist() {
        defaults.set(totalXP, forKey: "totalXP")
        defaults.set(currentStreak, forKey: "currentStreak")
        defaults.set(Array(completedLessonIDs), forKey: "completedLessonIDs")
        if let data = try? JSONEncoder().encode(performanceByLessonID) {
            defaults.set(data, forKey: "performanceByLessonID")
        }
    }
}
