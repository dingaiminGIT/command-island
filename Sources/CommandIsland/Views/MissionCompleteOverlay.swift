import AppKit
import SwiftUI

struct MissionCompleteOverlay: View {
    let title: String
    let subtitle: String
    let xp: Int
    let totalXP: Int
    let accent: Color
    let primaryTitle: String
    let primaryAction: () -> Void
    let secondaryTitle: String
    let secondaryAction: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var displayedXP = 0

    var body: some View {
        ZStack {
            Color.black
                .opacity(appeared ? 0.34 : 0)
                .ignoresSafeArea()

            SuccessBurst(active: appeared && !reduceMotion, accent: accent)
                .frame(width: 390, height: 390)

            VStack(spacing: 18) {
                successBeacon

                VStack(spacing: 7) {
                    Text("信标已点亮")
                        .font(.caption.bold())
                        .tracking(1.5)
                        .foregroundStyle(accent)

                    Text(title)
                        .font(.system(size: 30, weight: .bold, design: .rounded))

                    Text(subtitle)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 360)
                }

                HStack(spacing: 10) {
                    if xp > 0 {
                        Label("+\(displayedXP) XP", systemImage: "sparkles")
                            .foregroundStyle(.yellow)
                    } else {
                        Label("熟练度已巩固", systemImage: "arrow.triangle.2.circlepath")
                            .foregroundStyle(accent)
                    }
                    Divider()
                        .frame(height: 18)
                    Text("累计 \(totalXP) XP")
                        .foregroundStyle(.secondary)
                }
                .font(.callout.monospacedDigit().weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(.yellow.opacity(0.10), in: Capsule())

                HStack(spacing: 10) {
                    Button(secondaryTitle, action: secondaryAction)
                        .keyboardShortcut(.cancelAction)
                    Button(primaryTitle, action: primaryAction)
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
                    .stroke(accent.opacity(0.35), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.28), radius: 42, y: 18)
            .scaleEffect(appeared ? 1 : 0.78)
            .opacity(appeared ? 1 : 0)
        }
        .accessibilityElement(children: .contain)
        .onAppear {
            CompletionFeedback.play()

            withAnimation(
                reduceMotion
                    ? .easeOut(duration: 0.18)
                    : .spring(response: 0.48, dampingFraction: 0.72)
            ) {
                appeared = true
            }

            guard xp > 0 else {
                return
            }

            guard !reduceMotion else {
                displayedXP = xp
                return
            }

            Task { @MainActor in
                let steps = min(max(xp / 5, 6), 16)
                for step in 1...steps {
                    try? await Task.sleep(for: .milliseconds(35))
                    displayedXP = Int((Double(step) / Double(steps)) * Double(xp))
                }
            }
        }
    }

    private var successBeacon: some View {
        ZStack {
            Circle()
                .stroke(accent.opacity(0.18), lineWidth: 2)
                .frame(width: 104, height: 104)
                .scaleEffect(appeared && !reduceMotion ? 1.28 : 0.9)
                .opacity(appeared ? 0 : 1)

            Circle()
                .fill(accent.opacity(0.13))
                .frame(width: 92, height: 92)

            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 58))
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, accent)
                .symbolEffect(.bounce, value: appeared)
        }
        .animation(.easeOut(duration: 0.75), value: appeared)
    }
}

private struct SuccessBurst: View {
    let active: Bool
    let accent: Color

    private let colors: [Color] = [.cyan, .mint, .yellow, .orange, .purple]

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ForEach(0..<18, id: \.self) { index in
                    Capsule()
                        .fill(index.isMultiple(of: 3) ? accent : colors[index % colors.count])
                        .frame(width: index.isMultiple(of: 2) ? 7 : 5, height: 16)
                        .rotationEffect(.degrees(Double(index) * 47))
                        .offset(
                            x: active ? cos(Double(index) * .pi * 2 / 18) * 170 : 0,
                            y: active ? sin(Double(index) * .pi * 2 / 18) * 150 : 0
                        )
                        .opacity(active ? 0 : 0.95)
                }
            }
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .animation(.easeOut(duration: 0.85), value: active)
        .allowsHitTesting(false)
    }
}

@MainActor
private enum CompletionFeedback {
    private static let sound = NSSound(named: NSSound.Name("Glass"))

    static func play() {
        sound?.stop()
        sound?.volume = 0.38
        sound?.play()
    }
}
