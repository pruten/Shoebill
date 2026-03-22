import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @AppStorage("romPath") private var romPath = ""
    @AppStorage("rootKernelPath") private var kernelPath = "/unix"
    @AppStorage("memorySize") private var memorySize = 16
    @AppStorage("verboseState") private var verbose = true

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

    private let resolutionPresets: [(String, Int, Int)] = [
        ("640 x 480", 640, 480),
        ("800 x 600", 800, 600),
        ("1024 x 768", 1024, 768),
        ("1152 x 870", 1152, 870),
        ("1280 x 1024", 1280, 1024),
    ]

    var body: some View {
        TabView {
            generalTab
                .tabItem { Label("General", systemImage: "gearshape") }
            disksTab
                .tabItem { Label("Disks", systemImage: "internaldrive") }
            displayTab
                .tabItem { Label("Display", systemImage: "display") }
        }
        .frame(width: 520, height: 400)
        .padding()
    }

    private var generalTab: some View {
        Form {
            Section("ROM") {
                PathPicker(label: "Mac II ROM", path: $romPath)
            }
            Section("Memory") {
                Picker("RAM Size", selection: $memorySize) {
                    ForEach(memorySizes, id: \.self) { size in
                        Text("\(size) MB").tag(size)
                    }
                }
            }
            Section("Boot Options") {
                HStack {
                    Text("Kernel path on disk")
                    Spacer()
                    TextField("/unix", text: $kernelPath)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 160)
                }
                Toggle("Verbose Boot", isOn: $verbose)
            }
        }
        .formStyle(.grouped)
    }

    private var disksTab: some View {
        Form {
            Section("SCSI Devices") {
                PathPicker(label: "SCSI 0 (boot disk)", path: $scsiPath0)
                PathPicker(label: "SCSI 1", path: $scsiPath1)
                PathPicker(label: "SCSI 2", path: $scsiPath2)
                PathPicker(label: "SCSI 3", path: $scsiPath3)
                PathPicker(label: "SCSI 4", path: $scsiPath4)
                PathPicker(label: "SCSI 5", path: $scsiPath5)
                PathPicker(label: "SCSI 6", path: $scsiPath6)
            }
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SCSI 0 must be the bootable A/UX hard disk image (.dsk).")
                        .font(.caption)
                    Text("Do NOT put an install CD/ISO at SCSI 0 — use SCSI 1+ for CD images.")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var displayTab: some View {
        Form {
            Section("Screen Resolution") {
                Picker("Preset", selection: Binding(
                    get: {
                        resolutionPresets.firstIndex { $0.1 == screenWidth && $0.2 == screenHeight } ?? -1
                    },
                    set: { idx in
                        if idx >= 0 && idx < resolutionPresets.count {
                            screenWidth = resolutionPresets[idx].1
                            screenHeight = resolutionPresets[idx].2
                        }
                    }
                )) {
                    ForEach(Array(resolutionPresets.enumerated()), id: \.offset) { idx, preset in
                        Text(preset.0).tag(idx)
                    }
                    Text("Custom").tag(-1)
                }

                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Text("W:")
                            .foregroundStyle(.secondary)
                        TextField("", value: $screenWidth, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 70)
                    }
                    Text("\u{00D7}")
                        .foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        Text("H:")
                            .foregroundStyle(.secondary)
                        TextField("", value: $screenHeight, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 70)
                    }
                    Spacer()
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
        LabeledContent(label) {
            HStack(spacing: 6) {
                TextField("Not set", text: $path)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Button("Browse\u{2026}") {
                    let panel = NSOpenPanel()
                    panel.canChooseFiles = true
                    panel.allowsMultipleSelection = false
                    panel.canChooseDirectories = false
                    if panel.runModal() == .OK, let url = panel.url {
                        path = url.path
                    }
                }
                .fixedSize()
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
}
