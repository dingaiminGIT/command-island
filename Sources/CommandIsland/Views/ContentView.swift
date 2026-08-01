import SwiftUI

struct ContentView: View {
    @Bindable var store: GameStore

    var body: some View {
        NavigationSplitView {
            SidebarView(store: store)
                .navigationSplitViewColumnWidth(min: 210, ideal: 235, max: 270)
        } detail: {
            detail
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch store.selection {
        case .overview:
            HomeView(store: store)
        case .statistics:
            StatisticsView(store: store)
        case .vim:
            VimTrainingView(store: store)
        case .grep, .sed, .awk:
            ShellTrainingView(store: store, module: store.selection)
                .id(store.selection)
        }
    }
}
