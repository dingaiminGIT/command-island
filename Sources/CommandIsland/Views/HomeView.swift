import AppKit
import SwiftUI

struct HomeView: View {
    let store: GameStore

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                hero

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("选择今天要登陆的岛")
                            .font(.title2.bold())
                        Text("每次只练一个动作，完成后再进入混合挑战。")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(TrainingModule.practiceModules) { module in
                        ModuleCard(
                            module: module,
                            completed: store.completedCount(for: module),
                            total: Curriculum.lessonCount(for: module),
                            progress: store.progress(for: module)
                        ) {
                            store.selection = module
                        }
                    }
                }

                dailyMission
            }
            .padding(28)
            .frame(maxWidth: 1_040)
            .frame(maxWidth: .infinity)
        }
        .background {
            LinearGradient(
                colors: [
                    Color.cyan.opacity(0.10),
                    Color.clear,
                    Color.indigo.opacity(0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        }
        .navigationTitle("今日航线")
    }

    private var hero: some View {
        HStack(spacing: 24) {
            appIcon

            VStack(alignment: .leading, spacing: 10) {
                Text("COMMAND ISLAND · 命令岛")
                    .font(.caption.weight(.bold))
                    .tracking(1.5)
                    .foregroundStyle(.cyan)

                Text("把命令练成直觉")
                    .font(.system(size: 36, weight: .bold, design: .rounded))

                Text("真实输入、逐层提示、即时复盘。今天从一个两分钟的小任务开始。")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    XPBadge(xp: store.totalXP)
                    Label("\(store.completedLessonIDs.count) 个任务完成", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.mint)
                }
            }
            Spacer()
        }
        .padding(24)
        .islandCard()
    }

    @ViewBuilder
    private var appIcon: some View {
        if let url = packagedIconURL ?? Bundle.module.url(forResource: "AppIconMaster", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: 142, height: 142)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: .cyan.opacity(0.2), radius: 24, y: 10)
        } else {
            Image(systemName: "terminal.fill")
                .font(.system(size: 62))
                .foregroundStyle(.cyan)
                .frame(width: 142, height: 142)
                .background(.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 28))
        }
    }

    private var packagedIconURL: URL? {
        guard let resources = Bundle.main.resourceURL,
              let resourceBundle = Bundle(
                url: resources.appendingPathComponent("CommandIsland_CommandIsland.bundle")
              )
        else {
            return nil
        }
        return resourceBundle.url(forResource: "AppIconMaster", withExtension: "png")
    }

    private var dailyMission: some View {
        HStack(spacing: 16) {
            Image(systemName: "flag.checkered")
                .font(.title2)
                .foregroundStyle(.orange)
                .frame(width: 42, height: 42)
                .background(.orange.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text("今日委托")
                    .font(.headline)
                Text("完成任意 2 个训练任务，点亮岛心信标。")
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(min(store.completedLessonIDs.count, 2))/2")
                .font(.title3.monospacedDigit().bold())
        }
        .padding(18)
        .islandCard()
    }
}

private struct ModuleCard: View {
    let module: TrainingModule
    let completed: Int
    let total: Int
    let progress: Double
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: module.systemImage)
                        .font(.title2)
                        .foregroundStyle(module.tint)
                        .frame(width: 48, height: 48)
                        .background(module.tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 14))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .foregroundStyle(.tertiary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(module.title)
                        .font(.title3.bold())
                    Text(module.subtitle)
                        .foregroundStyle(.secondary)
                }

                ProgressView(value: progress)
                    .tint(module.tint)

                Text("\(completed) / \(total) 个任务")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(18)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .islandCard()
    }
}
