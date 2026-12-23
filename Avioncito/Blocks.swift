import RealityKit
import UIKit
import simd

/// Greys and glows, in linear light. The dot effect turns them into patterns.
@MainActor
enum Shade {
    private struct Key: Hashable { var grey: Float, glow: Float }
    private static var cache: [Key: PhysicallyBasedMaterial] = [:]

    static func of(_ grey: Float, glow: Float = 0) -> PhysicallyBasedMaterial {
        let key = Key(grey: grey, glow: glow)
        if let known = cache[key] { return known }
        var m = PhysicallyBasedMaterial()
        m.baseColor = .init(tint: UIColor(white: CGFloat(pow(grey, 1 / 2.2)), alpha: 1))
        m.roughness = 1.0
        m.metallic = 0.0
        m.specular = 0.0
        if glow > 0 {
            m.emissiveColor = .init(color: .white)
            m.emissiveIntensity = glow
        }
        cache[key] = m
        return m
    }
}

/// Many boxes joined into one mesh per material, so a whole room costs a few draw calls.
@MainActor
struct Blocks {
    private struct Mesh { var positions: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = [], indices: [UInt32] = [], material: PhysicallyBasedMaterial }
    private var meshes: [String: Mesh] = [:]

    mutating func box(_ w: Float, _ h: Float, _ d: Float, at p: SIMD3<Float>, _ grey: Float, glow: Float = 0, turn: simd_quatf = .still) {
        var mesh = meshes["\(grey)/\(glow)"] ?? Mesh(material: Shade.of(grey, glow: glow))
        let half = SIMD3<Float>(w, h, d) / 2
        for axis in 0..<3 {
            for side in [-1, 1] as [Float] {
                var normal = SIMD3<Float>.zero, u = SIMD3<Float>.zero
                normal[axis] = side
                u[(axis + 1) % 3] = 1
                let v = cross(normal, u), first = UInt32(mesh.positions.count)
                for corner in [-u - v, u - v, u + v, v - u] {
                    mesh.positions.append(p + turn.act((normal + corner) * half))
                    mesh.normals.append(turn.act(normal))
                }
                mesh.indices += [0, 1, 2, 0, 2, 3].map { first + $0 }
            }
        }
        meshes["\(grey)/\(glow)"] = mesh
    }

    func entity() -> Entity {
        let root = Entity()
        for mesh in meshes.values {
            var d = MeshDescriptor()
            d.positions = .init(mesh.positions)
            d.normals = .init(mesh.normals)
            d.primitives = .triangles(mesh.indices)
            guard let resource = try? MeshResource.generate(from: [d]) else { continue }
            root.addChild(ModelEntity(mesh: resource, materials: [mesh.material]))
        }
        return root
    }
}

extension simd_quatf {
    static let still = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
    static func x(_ a: Float) -> simd_quatf { simd_quatf(angle: a, axis: [1, 0, 0]) }
    static func y(_ a: Float) -> simd_quatf { simd_quatf(angle: a, axis: [0, 1, 0]) }
    static func z(_ a: Float) -> simd_quatf { simd_quatf(angle: a, axis: [0, 0, 1]) }
}

func mix(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ t: Float) -> SIMD3<Float> { a + (b - a) * t }

/// 0 to 1 with a soft start and end.
func ease(_ t: Float) -> Float {
    let x = min(max(t, 0), 1)
    return x * x * (3 - 2 * x)
}
