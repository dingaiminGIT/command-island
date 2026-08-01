import Foundation
import Observation

@MainActor
@Observable
final class ChallengeCountdown {
    private(set) var duration: Int
    private(set) var remaining: Int
    private(set) var hasStarted = false
    private(set) var isRunning = false
    private(set) var didExpire = false

    private var countdownTask: Task<Void, Never>?

    init(seconds: Int) {
        let safeDuration = max(seconds, 1)
        duration = safeDuration
        remaining = safeDuration
    }

    var elapsed: Int {
        duration - remaining
    }

    var isUrgent: Bool {
        isRunning && remaining <= 10
    }

    func startIfNeeded() {
        guard !hasStarted, !didExpire else { return }
        hasStarted = true
        isRunning = true

        countdownTask = Task { @MainActor [weak self] in
            guard let self else { return }

            while !Task.isCancelled, self.remaining > 0 {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, self.isRunning else { return }
                self.remaining -= 1
            }

            guard !Task.isCancelled, self.remaining == 0 else { return }
            self.isRunning = false
            self.didExpire = true
        }
    }

    func finish() {
        isRunning = false
        countdownTask?.cancel()
        countdownTask = nil
    }

    func reset(seconds: Int? = nil) {
        finish()
        if let seconds {
            duration = max(seconds, 1)
        }
        remaining = duration
        hasStarted = false
        didExpire = false
    }
}
