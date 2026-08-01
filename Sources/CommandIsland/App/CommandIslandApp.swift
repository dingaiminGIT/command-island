import AppKit
import SwiftUI

@main
struct CommandIslandApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store = GameStore()

    var body: some Scene {
        WindowGroup("命令岛") {
            ContentView(store: store)
                .frame(minWidth: 1_020, minHeight: 680)
        }
        .defaultSize(width: 1_180, height: 760)
        .windowResizability(.contentMinSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}
