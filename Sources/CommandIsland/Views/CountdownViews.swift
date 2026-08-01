import AppKit
import SwiftUI

struct ChallengeCountdownBadge: View {
    let countdown: ChallengeCountdown
    let enabled: Bool
    let accent: Color
    let onEnable: () -> Void

    @State private var warningPlayed = false

    var body: some View {
        Group {
            if enabled {
                HStack(spacing: 8) {
                    Image(systemName: countdown.isUrgent ? "timer.circle.fill" : "timer")
                        .symbolEffect(.pulse, options: .repeating, isActive: countdown.isUrgent)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(timeText)
                            .font(.callout.monospacedDigit().bold())
                            .contentTransition(.numericText())

                        Text(statusText)
                            .font(.system(size: 9, weight: .medium))
                            .opacity(0.72)
                    }
                }
                .foregroundStyle(countdown.isUrgent ? .red : accent)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(
                    (countdown.isUrgent ? Color.red : accent).opacity(0.11),
                    in: Capsule()
                )
                .overlay {
                    Capsule()
                        .stroke(
                            (countdown.isUrgent ? Color.red : accent).opacity(countdown.isUrgent ? 0.5 : 0.18),
                            lineWidth: 1
                        )
                }
            } else {
                Button(action: onEnable) {
                    Label("开启 \(countdown.duration) 秒挑战", systemImage: "timer")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .onChange(of: countdown.remaining) { _, newValue in
            if newValue == 5, !warningPlayed {
                warningPlayed = true
                CountdownFeedback.warning()
            }
            if newValue > 5 {
                warningPlayed = false
            }
        }
    }

    private var timeText: String {
        String(format: "%02d:%02d", countdown.remaining / 60, countdown.remaining % 60)
    }

    private var statusText: String {
        if countdown.didExpire {
            return "时间到"
        }
        if countdown.isRunning {
            return countdown.isUrgent ? "最后冲刺" : "挑战进行中"
        }
        if countdown.hasStarted {
            return "挑战完成"
        }
        return "首次操作开始"
    }
}

struct TimeUpOverlay: View {
    let accent: Color
    let retryAction: () -> Void
    let untimedAction: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black
                .opacity(appeared ? 0.38 : 0)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(.red.opacity(0.13))
                        .frame(width: 92, height: 92)
                    Image(systemName: "hourglass.bottomhalf.filled")
                        .font(.system(size: 48))
                        .foregroundStyle(.red)
                        .symbolEffect(.bounce, value: appeared)
                }

                VStack(spacing: 7) {
                    Text("时间到")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                    Text("别急，这次已经让大脑记住了一部分。\n立即再来一次，通常会快很多。")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                HStack(spacing: 10) {
                    Button("不计时练习", action: untimedAction)
                        .keyboardShortcut(.cancelAction)
                    Button("立即重试", action: retryAction)
                        .buttonStyle(.borderedProminent)
                        .tint(accent)
                        .keyboardShortcut(.defaultAction)
                }
            }
            .padding(.horizontal, 38)
            .padding(.vertical, 30)
            .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(.red.opacity(0.28), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.3), radius: 42, y: 18)
            .scaleEffect(appeared ? 1 : 0.82)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            CountdownFeedback.expired()
            withAnimation(
                reduceMotion
                    ? .easeOut(duration: 0.18)
                    : .spring(response: 0.46, dampingFraction: 0.74)
            ) {
                appeared = true
            }
        }
    }
}

@MainActor
private enum CountdownFeedback {
    private static let warningSound = NSSound(named: NSSound.Name("Tink"))
    private static let expiredSound = NSSound(named: NSSound.Name("Basso"))

    static func warning() {
        warningSound?.stop()
        warningSound?.volume = 0.28
        warningSound?.play()
    }

    static func expired() {
        expiredSound?.stop()
        expiredSound?.volume = 0.30
        expiredSound?.play()
    }
}
