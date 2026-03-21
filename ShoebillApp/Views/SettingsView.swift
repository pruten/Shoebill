import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @AppStorage("romPath") private var romPath = ""
    @AppStorage("rootKernelPath") private var kernelPath = ""
    @AppStorage("memorySize") private var memorySize = 8
    @AppStorage("verboseState") private var verbose = false

    @AppStorage("scsiPath0") private var scsiPath0 = ""
    @AppStorage("scsiPath1") private var scsiPath1 = ""
    @AppStorage("scsiPath2") private var scsiPath2 = ""
    @AppStorage("scsiPath3") private var scsiPath3 = ""
    @AppStorage("scsiPath4") private var scsiPath4 = ""
    @AppStorage("scsiPath5") private var scsiPath5 = ""
    @AppStorage("scsiPath6") private var scsiPath6 = ""

    @AppStorage("screenWidth0") private var screenWidth = 640
    @AppStorage("screenHeight0") private var screenHeight = 480

    private let memorySizes = [4, 8, 16, 32, 64, 128, 256, 512]

    var body: some View {
        TabView {
            generalTab
                .tabItem { Label("General", systemImage: "gearshape") }
            disksTab
                .tabItem { Label("Disks", systemImage: "internaldrive") }
            displayTab
                .tabItem { Label("Display", systemImage: "display") }
        }
        .frame(width: 520, height: 380)
        .padding()
    }

    private var generalTab: some View {
        Form {
            Section("ROM & Kernel") {
                PathPicker(label: "ROM Path", path: $romPath)
                PathPicker(label: "Kernel Path", path: $kernelPath)
            }
            Section("Memory") {
                Picker("RAM Size (MB)", selection: $memorySize) {
                    ForEach(memorySizes, id: \.self) { size in
                        Text("\(size) MB").tag(size)
                    }
                }
            }
            Section("Boot") {
                Toggle("Verbose Boot", isOn: $verbose)
            }
        }
        .formStyle(.grouped)
    }

    private var disksTab: some View {
        Form {
            Section("SCSI Devices") {
                PathPicker(label: "SCSI 0", path: $scsiPath0)
                PathPicker(label: "SCSI 1", path: $scsiPath1)
                PathPicker(label: "SCSI 2", path: $scsiPath2)
                PathPicker(label: "SCSI 3", path: $scsiPath3)
                PathPicker(label: "SCSI 4", path: $scsiPath4)
                PathPicker(label: "SCSI 5", path: $scsiPath5)
                PathPicker(label: "SCSI 6", path: $scsiPath6)
            }
        }
        .formStyle(.grouped)
    }

    private var displayTab: some View {
        Form {
            Section("Screen Resolution") {
                HStack {
                    Text("Width")
                    TextField("Width", value: $screenWidth, format: .number)
                        .frame(width: 80)
                    Text("x")
                    Text("Height")
                    TextField("Height", value: $screenHeight, format: .number)
                        .frame(width: 80)
                }
            }
            Section {
                Text("Changes take effect on next emulator start.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

struct PathPicker: View {
    let label: String
    @Binding var path: String

    var body: some View {
        HStack {
            TextField(label, text: $path)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1)
                .truncationMode(.middle)
            Button("Browse...") {
                let panel = NSOpenPanel()
                panel.canChooseFiles = true
                panel.allowsMultipleSelection = false
                panel.canChooseDirectories = false
                if panel.runModal() == .OK, let url = panel.url {
                    path = url.path
                }
            }
            if !path.isEmpty {
                Button {
                    path = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

