import SwiftUI

@Observable
final class EmulatorViewModel {
    let bridge = ShoebillBridge()
    private(set) var isRunning = false
    private(set) var isMouseCaptured = false
    private(set) var isKeyboardCaptured = false
    var errorMessage: String?

    private var keyboardHandler: KeyboardHandler?
    private let mouseHandler = MouseHandler()

    var screenSlot: UInt8 = 9

    func startEmulator() {
        guard !isRunning else { return }
        errorMessage = nil

        let defaults = UserDefaults.standard
        let romPath = defaults.string(forKey: "romPath") ?? ""
        let kernelPath = defaults.string(forKey: "rootKernelPath") ?? ""
        let memSize = defaults.integer(forKey: "memorySize")
        let verbose = defaults.bool(forKey: "verboseState")

        guard !romPath.isEmpty else {
            errorMessage = "ROM path is not set. Open Settings to configure."
            return
        }
        guard !kernelPath.isEmpty else {
            errorMessage = "Kernel path is not set. Open Settings to configure."
            return
        }

        var scsiPaths: [String?] = []
        for i in 0..<7 {
            let p = defaults.string(forKey: "scsiPath\(i)")
            scsiPaths.append(p?.isEmpty == false ? p : nil)
        }

        let screenWidth = UInt16(defaults.integer(forKey: "screenWidth0").clamped(to: 512...2560))
        let screenHeight = UInt16(defaults.integer(forKey: "screenHeight0").clamped(to: 342...1600))

        let config = ShoebillBridge.EmulatorConfig(
            romPath: romPath,
            kernelPath: kernelPath,
            ramSizeMB: UInt32(max(1, min(1024, memSize))),
            verbose: verbose,
            scsiPaths: scsiPaths,
            screenWidth: screenWidth,
            screenHeight: screenHeight,
            screenSlot: screenSlot
        )

        do {
            try bridge.initialize(with: config)
            bridge.start()
            isRunning = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func stopEmulator() {
        guard isRunning else { return }
        releaseInput()
        bridge.stop()
        isRunning = false
    }

    func captureInput() {
        guard isRunning, !isMouseCaptured else { return }
        mouseHandler.capture()
        isMouseCaptured = true

        if keyboardHandler == nil {
            keyboardHandler = KeyboardHandler(bridge: bridge)
        }
        keyboardHandler?.startCapturing()
        isKeyboardCaptured = true
    }

    func releaseInput() {
        mouseHandler.release()
        isMouseCaptured = false
        keyboardHandler?.stopCapturing()
        isKeyboardCaptured = false
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
