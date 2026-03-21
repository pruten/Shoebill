import AppKit

final class MouseHandler {
    private(set) var isCaptured = false

    func capture() {
        guard !isCaptured else { return }
        isCaptured = true
        CGAssociateMouseAndMouseCursorPosition(0)
        NSCursor.hide()
    }

    func release() {
        guard isCaptured else { return }
        isCaptured = false
        CGAssociateMouseAndMouseCursorPosition(1)
        NSCursor.unhide()
    }

    deinit {
        if isCaptured { release() }
    }
}
