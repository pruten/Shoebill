import SwiftUI

struct ContentView: View {
    @Environment(EmulatorViewModel.self) private var viewModel

    var body: some View {
        ZStack {
            if viewModel.isRunning {
                EmulatorScreenView()
            } else {
                startupView
            }
        }
        .frame(minWidth: 512, minHeight: 342)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    if viewModel.isRunning {
                        viewModel.stopEmulator()
                    } else {
                        viewModel.startEmulator()
                    }
                } label: {
                    Label(
                        viewModel.isRunning ? "Stop" : "Run",
                        systemImage: viewModel.isRunning ? "stop.fill" : "play.fill"
                    )
                }
                .help(viewModel.isRunning ? "Stop emulator" : "Start emulator")

                if viewModel.isRunning {
                    Button {
                        if viewModel.isMouseCaptured {
                            viewModel.releaseInput()
                        } else {
                            viewModel.captureInput()
                        }
                    } label: {
                        Label(
                            viewModel.isMouseCaptured ? "Release Input" : "Capture Input",
                            systemImage: viewModel.isMouseCaptured ? "lock.fill" : "lock.open"
                        )
                    }
                    .help(viewModel.isMouseCaptured
                          ? "Release mouse and keyboard (Right-click)"
                          : "Capture mouse and keyboard (Click in window)")
                }
            }
        }
        .alert("Error", isPresented: .init(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK") { viewModel.errorMessage = nil }
            Button("Open Settings") {
                viewModel.errorMessage = nil
                NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            }
        } message: {
            if let msg = viewModel.errorMessage {
                Text(msg)
            }
        }
    }

    private var startupView: some View {
        VStack(spacing: 20) {
            Image(systemName: "desktopcomputer")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)

            Text("Shoebill")
                .font(.largeTitle)
                .fontWeight(.semibold)

            Text("Macintosh II Emulator for A/UX")
                .font(.title3)
                .foregroundStyle(.secondary)

            VStack(spacing: 12) {
                Button("Start Emulator") {
                    viewModel.startEmulator()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button("Open Settings...") {
                    NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                }
                .controlSize(.regular)
            }
            .padding(.top, 8)

            VStack(spacing: 4) {
                Text("Configure ROM, kernel, and disk images in Settings before starting.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                Text("Click in the emulator window to capture mouse. Right-click to release.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(40)
    }
}

