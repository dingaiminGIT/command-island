import SwiftUI

struct IslandCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(.white.opacity(0.08), lineWidth: 1)
            }
    }
}

extension View {
    func islandCard() -> some View {
        modifier(IslandCardModifier())
    }
}

struct XPBadge: View {
    let xp: Int

    var body: some View {
        Label("\(xp) XP", systemImage: "sparkles")
            .font(.system(.caption, design: .rounded, weight: .semibold))
            .foregroundStyle(.yellow)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.yellow.opacity(0.12), in: Capsule())
    }
}
