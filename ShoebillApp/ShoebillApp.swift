import SwiftUI

@main
struct ShoebillApp: App {
    @State private var viewModel = EmulatorViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(viewModel)
        }
        .commands {
            CommandGroup(after: .appSettings) {
                Button("Run/Stop") {
                    if viewModel.isRunning {
                        viewModel.stopEmulator()
                    } else {
                        viewModel.startEmulator()
                    }
                }
                .keyboardShortcut("r", modifiers: .command)
            }
        }

        Settings {
            SettingsView()
        }
    }
}
