import SwiftUI

@main
struct LumenApp: App {
    @StateObject private var state = AppState.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(state)
                .frame(minWidth: 900, minHeight: 580)
                .background(state.theme.tint(value: 0.055))
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1060, height: 660)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}
