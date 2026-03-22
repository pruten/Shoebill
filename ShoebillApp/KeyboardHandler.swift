import AppKit

final class KeyboardHandler {
    private let bridge: ShoebillBridge
    private var localMonitor: Any?
    private var keyMap: [UInt16: (adbCode: UInt8, modifier: UInt8)] = [:]
    private var charMap: [Character: (adbCode: UInt8, modifier: UInt8)] = [:]

    init(bridge: ShoebillBridge) {
        self.bridge = bridge
        buildKeyMaps()
    }

    func startCapturing() {
        guard localMonitor == nil else { return }
        localMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .keyUp, .flagsChanged]
        ) { [weak self] event in
            guard let self else { return event }
            return self.handleEvent(event) ? nil : event
        }
    }

    func stopCapturing() {
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
    }

    private func handleEvent(_ event: NSEvent) -> Bool {
        switch event.type {
        case .flagsChanged:
            let mask = UInt8((event.modifierFlags.rawValue >> 16) & 0xFF)
            bridge.keyModifier(mask)
            if event.modifierFlags.contains(.command) { return false }
            return true

        case .keyDown, .keyUp:
            if event.modifierFlags.contains(.command) { return false }

            let isDown = event.type == .keyDown
            if let chars = event.charactersIgnoringModifiers?.lowercased(),
               let c = chars.first,
               let entry = charMap[c] {
                let combinedModifier = entry.modifier | UInt8((event.modifierFlags.rawValue >> 16) & 0xFF)
                bridge.keyModifier(combinedModifier)
                if isDown {
                    bridge.keyDown(entry.adbCode)
                } else {
                    bridge.keyUp(entry.adbCode)
                }
                return true
            }

            if let entry = keyMap[event.keyCode] {
                let combinedModifier = entry.modifier | UInt8((event.modifierFlags.rawValue >> 16) & 0xFF)
                bridge.keyModifier(combinedModifier)
                if isDown {
                    bridge.keyDown(entry.adbCode)
                } else {
                    bridge.keyUp(entry.adbCode)
                }
                return true
            }
            return true

        default:
            return false
        }
    }

    private func buildKeyMaps() {
        let plain: [(Character, UInt8)] = [
            ("a", 0x00), ("b", 0x0B), ("c", 0x08), ("d", 0x02),
            ("e", 0x0E), ("f", 0x03), ("g", 0x05), ("h", 0x04),
            ("i", 0x22), ("j", 0x26), ("k", 0x28), ("l", 0x25),
            ("m", 0x2E), ("n", 0x2D), ("o", 0x1F), ("p", 0x23),
            ("q", 0x0C), ("r", 0x0F), ("s", 0x01), ("t", 0x11),
            ("u", 0x20), ("v", 0x09), ("w", 0x0D), ("x", 0x07),
            ("y", 0x10), ("z", 0x06),
            ("0", 0x1D), ("1", 0x12), ("2", 0x13), ("3", 0x14),
            ("4", 0x15), ("5", 0x17), ("6", 0x16), ("7", 0x1A),
            ("8", 0x1C), ("9", 0x19),
            ("`", 0x32), ("-", 0x1B), ("=", 0x18), ("[", 0x21),
            ("]", 0x1E), ("\\", 0x2A), (";", 0x29), ("'", 0x27),
            (",", 0x2B), (".", 0x2F), ("/", 0x2C), (" ", 0x31),
        ]
        for (c, adb) in plain {
            charMap[c] = (adb, 0)
        }

        let shifted: [(Character, UInt8)] = [
            ("~", 0x32), ("_", 0x1B), ("+", 0x18), ("{", 0x21),
            ("}", 0x1E), ("|", 0x2A), (":", 0x29), ("\"", 0x27),
            ("<", 0x2B), (">", 0x2F), ("?", 0x2C),
            (")", 0x1D), ("!", 0x12), ("@", 0x13), ("#", 0x14),
            ("$", 0x15), ("%", 0x17), ("^", 0x16), ("&", 0x1A),
            ("*", 0x1C), ("(", 0x19),
        ]
        let modShift: UInt8 = 1 << 1
        for (c, adb) in shifted {
            charMap[c] = (adb, modShift)
        }

        // macOS virtual key codes -> ADB
        let virtualKeys: [(UInt16, UInt8)] = [
            (0x7A, 0x7A), // F1
            (0x78, 0x78), // F2
            (0x63, 0x63), // F3
            (0x76, 0x76), // F4
            (0x60, 0x60), // F5
            (0x61, 0x61), // F6
            (0x62, 0x62), // F7
            (0x64, 0x64), // F8
            (0x65, 0x65), // F9
            (0x6D, 0x6D), // F10
            (0x67, 0x67), // F11
            (0x6F, 0x6F), // F12
            (0x7E, 0x3E), // Up
            (0x7D, 0x3D), // Down
            (0x7C, 0x3C), // Right
            (0x7B, 0x3B), // Left
            (0x75, 0x75), // Forward Delete
            (0x33, 0x33), // Backspace
            (0x24, 0x24), // Return
            (0x4C, 0x24), // Enter (numpad)
            (0x35, 0x35), // Escape
            (0x30, 0x30), // Tab
        ]
        for (vk, adb) in virtualKeys {
            keyMap[vk] = (adb, 0)
        }
    }

    deinit {
        stopCapturing()
    }
}
