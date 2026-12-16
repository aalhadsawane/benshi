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
            MenuBarLabel(state: state)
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
    @ObservedObject var state: AppState
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Image(systemName: state.isRunning ? "captions.bubble.fill" : "captions.bubble")
            .task {
                state.registerSettingsOpener { section in
                    state.settings.settingsSection = section
                    openWindow(id: "settings")
                    NSApp.activate(ignoringOtherApps: true)
                }
                let arguments = CommandLine.arguments
                if let index = arguments.firstIndex(of: "--section"),
                    index + 1 < arguments.count,
                    let section = SettingsSection(rawValue: arguments[index + 1])
                {
                    state.settings.settingsSection = section
                }
                guard arguments.contains("--settings") else { return }
                try? await Task.sleep(for: .seconds(0.8))
                state.openSettings(state.settings.settingsSection)
            }
    }
}
