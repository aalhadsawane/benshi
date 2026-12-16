import AppKit
import SwiftUI

@main
struct BenshiApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        MenuBarExtra {
            MenuView()
                .environmentObject(state)
                .environmentObject(state.settings)
        } label: {
            MenuBarLabel(isRunning: state.isRunning)
        }
        .menuBarExtraStyle(.window)

        Window("Benshi Settings", id: "settings") {
            SettingsView()
                .environmentObject(state)
                .environmentObject(state.settings)
        }
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
    }
}

struct MenuBarLabel: View {
    let isRunning: Bool
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Image(systemName: isRunning ? "captions.bubble.fill" : "captions.bubble")
            .task {
                guard CommandLine.arguments.contains("--settings") else { return }
                try? await Task.sleep(for: .seconds(0.8))
                openWindow(id: "settings")
                NSApp.activate(ignoringOtherApps: true)
            }
    }
}
