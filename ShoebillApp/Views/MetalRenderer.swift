import MetalKit

final class MetalRenderer: NSObject, MTKViewDelegate {
    private let device: MTLDevice
    private let commandQueue: MTLCommandQueue
    private let pipelineState: MTLRenderPipelineState
    private var texture: MTLTexture?
    private var currentWidth: Int = 0
    private var currentHeight: Int = 0

    var frameProvider: (() -> ShoebillVideoFrame)?
    var onFrameRendered: (() -> Void)?

    init?(mtkView: MTKView) {
        guard let device = mtkView.device ?? MTLCreateSystemDefaultDevice(),
              let commandQueue = device.makeCommandQueue()
        else { return nil }

        self.device = device
        self.commandQueue = commandQueue
        mtkView.device = device

        let library = device.makeDefaultLibrary() ?? {
            let source = """
            #include <metal_stdlib>
            using namespace metal;

            struct VertexOut {
                float4 position [[position]];
                float2 texCoord;
            };

            vertex VertexOut vertexShader(uint vertexID [[vertex_id]]) {
                float2 positions[] = {
                    float2(-1, -1), float2( 1, -1),
                    float2(-1,  1), float2( 1,  1)
                };
                float2 texCoords[] = {
                    float2(0, 1), float2(1, 1),
                    float2(0, 0), float2(1, 0)
                };
                VertexOut out;
                out.position = float4(positions[vertexID], 0, 1);
                out.texCoord = texCoords[vertexID];
                return out;
            }

            fragment float4 fragmentShader(VertexOut in [[stage_in]],
                                           texture2d<float> tex [[texture(0)]]) {
                constexpr sampler s(mag_filter::nearest, min_filter::nearest);
                return tex.sample(s, in.texCoord);
            }
            """
            return try! device.makeLibrary(source: source, options: nil)
        }()

        let pipelineDescriptor = MTLRenderPipelineDescriptor()
        pipelineDescriptor.vertexFunction = library.makeFunction(name: "vertexShader")
        pipelineDescriptor.fragmentFunction = library.makeFunction(name: "fragmentShader")
        pipelineDescriptor.colorAttachments[0].pixelFormat = mtkView.colorPixelFormat

        do {
            pipelineState = try device.makeRenderPipelineState(descriptor: pipelineDescriptor)
        } catch {
            return nil
        }

        super.init()
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let frame = frameProvider?(),
              let buffer = frame.buffer,
              frame.width > 0, frame.height > 0
        else {
            drawBlack(in: view)
            return
        }

        updateTextureIfNeeded(width: frame.width, height: frame.height)

        guard let texture else {
            drawBlack(in: view)
            return
        }

        let region = MTLRegionMake2D(0, 0, frame.width, frame.height)
        texture.replace(region: region, mipmapLevel: 0,
                       withBytes: buffer, bytesPerRow: frame.width * 4)

        guard let drawable = view.currentDrawable,
              let descriptor = view.currentRenderPassDescriptor,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor)
        else { return }

        encoder.setRenderPipelineState(pipelineState)
        encoder.setFragmentTexture(texture, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        encoder.endEncoding()

        commandBuffer.present(drawable)
        commandBuffer.commit()

        onFrameRendered?()
    }

    private func updateTextureIfNeeded(width: Int, height: Int) {
        if width == currentWidth && height == currentHeight && texture != nil { return }
        let desc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: width, height: height,
            mipmapped: false
        )
        desc.usage = .shaderRead
        texture = device.makeTexture(descriptor: desc)
        currentWidth = width
        currentHeight = height
    }

    private func drawBlack(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let descriptor = view.currentRenderPassDescriptor,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor)
        else { return }
        encoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
