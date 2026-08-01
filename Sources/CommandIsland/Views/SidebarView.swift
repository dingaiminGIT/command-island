import SwiftUI

struct SidebarView: View {
    @Bindable var store: GameStore

    var body: some View {
        List(selection: $store.selection) {
            Section {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(TrainingModule.overview.title)
                        Text(TrainingModule.overview.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: TrainingModule.overview.systemImage)
                        .foregroundStyle(TrainingModule.overview.tint)
                        .frame(width: 18)
                }
                .tag(TrainingModule.overview)

                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(TrainingModule.statistics.title)
                        Text(TrainingModule.statistics.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: TrainingModule.statistics.systemImage)
                        .foregroundStyle(TrainingModule.statistics.tint)
                        .frame(width: 18)
                }
                .tag(TrainingModule.statistics)
            }

            Section("训练岛屿") {
                ForEach(TrainingModule.practiceModules) { module in
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(module.shortTitle)
                                Spacer()
                                Text("\(store.completedCount(for: module))/\(Curriculum.lessonCount(for: module))")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.tertiary)
                            }
                            Text(module.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    } icon: {
                        Image(systemName: module.systemImage)
                            .foregroundStyle(module.tint)
                            .frame(width: 18)
                    }
                    .tag(module)
                }
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .bottom) {
            HStack {
                Label("\(store.totalXP) XP", systemImage: "sparkles")
                Spacer()
                Label("\(store.currentStreak) 天", systemImage: "flame.fill")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(.bar)
        }
        .navigationTitle("命令岛")
    }
}
