import Metal
import RealityKit
import os
import simd

/// Post effect that turns RealityKit's lit frame into large black and white pixels.
final class DotEffect: PostProcessEffect, @unchecked Sendable {
    /// What the stage sets every frame.
    struct Look: Sendable {
        var camera = matrix_identity_float4x4
        var previousCamera = matrix_identity_float4x4
        var focusDistance: Float = 8
        var focusStrength: Float = 1
        var motionStrength: Float = 0.8
        /// 1 right after a gust, then fades to 0.
        var wind: Float = 0
        var clock: Float = 0
        /// Rising air near the hero: centre x, half width, top, and 1 when there is one.
        var column = SIMD4<Float>.zero
        /// 1 for warm air that shimmers, 0 for air that is blown.
        var hot: Float = 0
    }

    /// Matches `DotUniforms` in Dots.metal.
    private struct Uniforms {
        var unproject: float4x4
        var toWorld: float4x4
        var before: float4x4
        var column: SIMD4<Float>
        var shift: SIMD2<Float>
        var focus: Float
        var defocus: Float
        var motion: Float
        var wind: Float
        var clock: Float
        var hot: Float
        var exposure: Float
    }

    /// About this many game pixels across, each a whole number of screen pixels.
    private static let columns: Float = 640

    private let look = OSAllocatedUnfairLock(initialState: Look())
    // Only the render callbacks below touch these.
    private var reduce: MTLComputePipelineState?
    private var enlarge: MTLComputePipelineState?
    private var small: MTLTexture?

    private let drawn = OSAllocatedUnfairLock(initialState: false)

    /// Whether at least one frame has gone through the effect.
    var hasDrawn: Bool { drawn.withLock { $0 } }

    func set(_ value: Look) { look.withLock { $0 = value } }

    func prepare(for device: any MTLDevice) {
        guard let library = device.makeDefaultLibrary() else { return }
        func pipeline(_ name: String) -> MTLComputePipelineState? {
            library.makeFunction(name: name).flatMap { try? device.makeComputePipelineState(function: $0) }
        }
        reduce = pipeline("reduceToDots")
        enlarge = pipeline("enlargeDots")
    }

    func postProcess(context: borrowing PostProcessEffectContext<any MTLCommandBuffer>) {
        let source = context.sourceColorTexture, target = context.targetColorTexture
        var cell = max(1, (Float(target.width) / Self.columns).rounded())
        guard let reduce, let enlarge,
              let small = smallTexture((target.width + Int(cell) - 1) / Int(cell), (target.height + Int(cell) - 1) / Int(cell), device: context.device),
              let encoder = context.commandBuffer.makeComputeCommandEncoder() else { return }
        let look = look.withLock { $0 }
        // The dot grid travels with the scene, in whole pixels, so it does not crawl.
        let scale = Float(small.height) * context.projection.columns.1.y / (2 * look.focusDistance)
        let eye = look.camera.columns.3
        func shift(_ v: Float) -> Float { (v * scale).rounded().truncatingRemainder(dividingBy: 4) + 4 }
        var uniforms = Uniforms(unproject: context.projection.inverse, toWorld: look.camera,
                                before: context.projection * look.previousCamera.inverse, column: look.column,
                                shift: [shift(eye.x), shift(-eye.y)], focus: look.focusDistance, defocus: look.focusStrength,
                                motion: look.motionStrength, wind: look.wind, clock: look.clock, hot: look.hot, exposure: 1)
        encoder.setComputePipelineState(reduce)
        encoder.setBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.setTexture(source, index: 0)
        encoder.setTexture(context.sourceDepthTexture, index: 1)
        encoder.setTexture(small, index: 2)
        dispatch(encoder, over: small)

        encoder.setComputePipelineState(enlarge)
        encoder.setBytes(&cell, length: MemoryLayout<Float>.size, index: 0)
        encoder.setTexture(small, index: 0)
        encoder.setTexture(target, index: 1)
        dispatch(encoder, over: target)
        encoder.endEncoding()
        drawn.withLock { $0 = true }
    }

    private func dispatch(_ encoder: any MTLComputeCommandEncoder, over size: any MTLTexture) {
        let group = 8
        encoder.dispatchThreadgroups(MTLSize(width: (size.width + group - 1) / group, height: (size.height + group - 1) / group, depth: 1),
                                     threadsPerThreadgroup: MTLSize(width: group, height: group, depth: 1))
    }

    private func smallTexture(_ width: Int, _ height: Int, device: any MTLDevice) -> (any MTLTexture)? {
        if let small, small.width == width, small.height == height { return small }
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r8Unorm, width: width, height: height, mipmapped: false)
        d.usage = [.shaderRead, .shaderWrite]
        d.storageMode = .private
        small = device.makeTexture(descriptor: d)
        return small
    }
}
