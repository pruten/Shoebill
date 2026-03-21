import Foundation

struct ShoebillVideoFrame {
    let buffer: UnsafePointer<UInt8>?
    let width: Int
    let height: Int
    let scanWidth: Int
    let depth: Int
}

final class ShoebillBridge {
    private var config = shoebill_config_t()
    private var pramData = [UInt8](repeating: 0, count: 256)
    private(set) var isInitialized = false

    struct EmulatorConfig {
        var romPath: String
        var kernelPath: String
        var ramSizeMB: UInt32
        var verbose: Bool
        var scsiPaths: [String?]
        var screenWidth: UInt16
        var screenHeight: UInt16
        var screenSlot: UInt8
    }

    func initialize(with emuConfig: EmulatorConfig) throws {
        memset(&config, 0, MemoryLayout<shoebill_config_t>.size)

        config.ram_size = emuConfig.ramSizeMB * 1024 * 1024
        config.aux_verbose = emuConfig.verbose
        config.debug_mode = false

        let romCString = strdup(emuConfig.romPath)
        let kernelCString = strdup(emuConfig.kernelPath)
        config.rom_path = UnsafePointer(romCString)
        config.aux_kernel_path = UnsafePointer(kernelCString)

        for i in 0..<min(7, emuConfig.scsiPaths.count) {
            if let path = emuConfig.scsiPaths[i], !path.isEmpty {
                shoebill_config_set_scsi_path(&config, Int32(i), strdup(path))
            }
        }

        loadPRAM()
        pramData.withUnsafeBufferPointer { buf in
            shoebill_config_set_pram(&config, buf.baseAddress!)
        }

        let pramValid = shoebill_config_pram_byte(&config, 0x0C) == 0x4E
            && shoebill_config_pram_byte(&config, 0x0D) == 0x75
            && shoebill_config_pram_byte(&config, 0x0E) == 0x4D
            && shoebill_config_pram_byte(&config, 0x0F) == 0x63
        if !pramValid {
            shoebill_validate_or_zap_pram(&pramData, true)
            pramData.withUnsafeBufferPointer { buf in
                shoebill_config_set_pram(&config, buf.baseAddress!)
            }
        }

        let result = shoebill_initialize(&config)
        guard result != 0 else {
            let msg = String(cString: shoebill_config_get_error(&config))
            throw ShoebillError.initializationFailed(msg)
        }

        let videoResult = shoebill_install_video_card(
            &config,
            emuConfig.screenSlot,
            emuConfig.screenWidth,
            emuConfig.screenHeight
        )
        guard videoResult != 0 else {
            let msg = String(cString: shoebill_config_get_error(&config))
            throw ShoebillError.videoCardFailed(msg)
        }

        isInitialized = true
    }

    func start() {
        guard isInitialized else { return }
        shoebill_start()
    }

    func stop() {
        shoebill_stop()
        savePRAM()
        isInitialized = false
    }

    func getVideoFrame(slot: UInt8) -> ShoebillVideoFrame {
        let info = shoebill_get_video_frame(slot, false)
        return ShoebillVideoFrame(
            buffer: info.buf,
            width: Int(info.width),
            height: Int(info.height),
            scanWidth: Int(info.scan_width),
            depth: Int(info.depth)
        )
    }

    func sendVBLInterrupt(slot: UInt8) {
        shoebill_send_vbl_interrupt(slot)
    }

    func keyDown(_ adbKeyCode: UInt8) {
        shoebill_key(1, adbKeyCode)
    }

    func keyUp(_ adbKeyCode: UInt8) {
        shoebill_key(0, adbKeyCode)
    }

    func keyModifier(_ mask: UInt8) {
        shoebill_key_modifier(mask)
    }

    func mouseMoveDelta(dx: Int32, dy: Int32) {
        shoebill_mouse_move_delta(dx, dy)
    }

    func mouseClick(down: Bool) {
        shoebill_mouse_click(down ? 1 : 0)
    }

    // MARK: - PRAM persistence

    private var pramURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("Shoebill", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("pram.bin")
    }

    private func loadPRAM() {
        if let data = try? Data(contentsOf: pramURL), data.count == 256 {
            pramData = [UInt8](data)
        } else {
            pramData = [UInt8](repeating: 0, count: 256)
            shoebill_validate_or_zap_pram(&pramData, true)
        }
    }

    private func savePRAM() {
        try? Data(pramData).write(to: pramURL)
    }
}

enum ShoebillError: LocalizedError {
    case initializationFailed(String)
    case videoCardFailed(String)

    var errorDescription: String? {
        switch self {
        case .initializationFailed(let msg): return "Initialization failed: \(msg)"
        case .videoCardFailed(let msg): return "Video card setup failed: \(msg)"
        }
    }
}
