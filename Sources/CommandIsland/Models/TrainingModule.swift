import SwiftUI

enum TrainingModule: String, CaseIterable, Identifiable, Codable, Sendable {
    case overview
    case statistics
    case vim
    case grep
    case sed
    case awk

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "今日航线"
        case .statistics: "训练报告"
        case .vim: "光标灯塔"
        case .grep: "搜索密林"
        case .sed: "替换工坊"
        case .awk: "数据矿场"
        }
    }

    var shortTitle: String {
        switch self {
        case .overview: "总览"
        case .statistics: "统计"
        case .vim: "Vim"
        case .grep: "grep"
        case .sed: "sed"
        case .awk: "awk"
        }
    }

    var subtitle: String {
        switch self {
        case .overview: "继续今天的训练"
        case .statistics: "耗时、成功率与薄弱项"
        case .vim: "移动、编辑与肌肉记忆"
        case .grep: "从日志中找到线索"
        case .sed: "批量修复文本"
        case .awk: "提取、过滤与统计"
        }
    }

    var systemImage: String {
        switch self {
        case .overview: "map.fill"
        case .statistics: "chart.xyaxis.line"
        case .vim: "cursorarrow.motionlines"
        case .grep: "magnifyingglass"
        case .sed: "arrow.triangle.2.circlepath"
        case .awk: "chart.bar.xaxis"
        }
    }

    var tint: Color {
        switch self {
        case .overview: .cyan
        case .statistics: .pink
        case .vim: .mint
        case .grep: .blue
        case .sed: .orange
        case .awk: .purple
        }
    }

    static var practiceModules: [TrainingModule] {
        [.vim, .grep, .sed, .awk]
    }
}
