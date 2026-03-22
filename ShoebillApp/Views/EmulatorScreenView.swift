import SwiftUI
import MetalKit

struct EmulatorScreenView: NSViewRepresentable {
    @Environment(EmulatorViewModel.self) private var viewModel

    func makeNSView(context: Context) -> MTKView {
        let mtkView = EmulatorMTKView()
        mtkView.device = MTLCreateSystemDefaultDevice()
        mtkView.colorPixelFormat = .bgra8Unorm
        mtkView.preferredFramesPerSecond = 60
        mtkView.isPaused = false
        mtkView.enableSetNeedsDisplay = false
        mtkView.layer?.isOpaque = true

        let renderer = MetalRenderer(mtkView: mtkView)
        context.coordinator.renderer = renderer
        context.coordinator.mtkView = mtkView
        mtkView.delegate = renderer
        mtkView.viewModel = viewModel

        return mtkView
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        let vm = viewModel
        if let emView = nsView as? EmulatorMTKView {
            emView.viewModel = vm
        }
        context.coordinator.renderer?.frameProvider = { [weak bridge = vm.bridge] in
            guard let bridge, vm.isRunning else { return ShoebillVideoFrame(buffer: nil, width: 0, height: 0, scanWidth: 0, depth: 0) }
            vm.metalRendering = true
            let frame = bridge.getVideoFrame(slot: vm.screenSlot)
            bridge.sendVBLInterrupt(slot: vm.screenSlot)
            return frame
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    class Coordinator {
        var renderer: MetalRenderer?
        weak var mtkView: MTKView?
    }
}

final class EmulatorMTKView: MTKView {
    var viewModel: EmulatorViewModel?

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {}
    override func keyUp(with event: NSEvent) {}
    override func flagsChanged(with event: NSEvent) {}

    override func mouseDown(with event: NSEvent) {
        guard let vm = viewModel else { return }
        if vm.isMouseCaptured {
            vm.bridge.mouseClick(down: true)
        } else if vm.isRunning {
            vm.captureInput()
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard let vm = viewModel, vm.isMouseCaptured else { return }
        vm.bridge.mouseClick(down: false)
    }

    override func rightMouseDown(with event: NSEvent) {
        guard let vm = viewModel, vm.isMouseCaptured else { return }
        vm.releaseInput()
    }

    override func mouseMoved(with event: NSEvent) {
        guard let vm = viewModel, vm.isMouseCaptured else { return }
        vm.bridge.mouseMoveDelta(dx: Int32(event.deltaX), dy: Int32(event.deltaY))
    }

    override func mouseDragged(with event: NSEvent) {
        mouseMoved(with: event)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas { removeTrackingArea(area) }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect],
            owner: self, userInfo: nil
        )
        addTrackingArea(area)
    }
}
