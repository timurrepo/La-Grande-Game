//
//  Engine3D.swift
//  Общие инструменты 3D: материалы, процедурные текстуры, готовые детали,
//  небо и время суток. Всё строится из примитивов SceneKit — без тяжёлых ассетов.
//

import SceneKit
import UIKit

// MARK: - Материалы

enum Mat {
    private static var cache: [String: SCNMaterial] = [:]

    static func color(_ hex: UInt32, rough: CGFloat = 0.8, metal: CGFloat = 0, emission: UInt32? = nil) -> SCNMaterial {
        let key = "\(hex)-\(rough)-\(metal)-\(emission ?? 0)"
        if let m = cache[key] { return m }
        let m = SCNMaterial()
        m.diffuse.contents = UIColor(rgb: hex)
        m.lightingModel = .physicallyBased
        m.roughness.contents = rough
        m.metalness.contents = metal
        if let e = emission { m.emission.contents = UIColor(rgb: e) }
        cache[key] = m
        return m
    }

    static func ui(_ c: UIColor) -> SCNMaterial {
        let m = SCNMaterial()
        m.diffuse.contents = c
        m.lightingModel = .physicallyBased
        m.roughness.contents = 0.7
        return m
    }

    static func glow(_ hex: UInt32) -> SCNMaterial {
        let key = "glow-\(hex)"
        if let m = cache[key] { return m }
        let m = SCNMaterial()
        m.diffuse.contents = UIColor(rgb: hex)
        m.emission.contents = UIColor(rgb: hex)
        m.lightingModel = .constant
        cache[key] = m
        return m
    }

    /// Фасад со светящимися окнами — окна загораются ночью через emission.intensity.
    static func facade(base: UInt32, window: UInt32, seed: Int) -> SCNMaterial {
        let size = CGSize(width: 64, height: 128)
        var rng = SeededRandom(seed: UInt64(seed + 11))
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let g = ctx.cgContext
            g.setFillColor(UIColor(rgb: base).cgColor)
            g.fill(CGRect(origin: .zero, size: size))
            for row in 0..<16 {
                for col in 0..<4 {
                    let lit = rng.next() % 100 < 55
                    g.setFillColor(lit ? UIColor(rgb: window).cgColor : UIColor(white: 0.12, alpha: 1).cgColor)
                    g.fill(CGRect(x: 6 + col * 15, y: 4 + row * 8, width: 9, height: 5))
                }
            }
        }
        let emissive = UIGraphicsImageRenderer(size: size).image { ctx in
            let g = ctx.cgContext
            g.setFillColor(UIColor.black.cgColor)
            g.fill(CGRect(origin: .zero, size: size))
            var rng2 = SeededRandom(seed: UInt64(seed + 11))
            for row in 0..<16 {
                for col in 0..<4 {
                    let lit = rng2.next() % 100 < 55
                    if lit {
                        g.setFillColor(UIColor(rgb: window).cgColor)
                        g.fill(CGRect(x: 6 + col * 15, y: 4 + row * 8, width: 9, height: 5))
                    }
                }
            }
        }
        let m = SCNMaterial()
        m.diffuse.contents = image
        m.diffuse.wrapS = .repeat
        m.diffuse.wrapT = .repeat
        m.emission.contents = emissive
        m.emission.wrapS = .repeat
        m.emission.wrapT = .repeat
        m.emission.intensity = 0
        m.lightingModel = .physicallyBased
        m.roughness.contents = 0.6
        facades.append(m)
        return m
    }

    /// Все фасады — чтобы включать окна ночью разом.
    private(set) static var facades: [SCNMaterial] = []

    static func setNightGlow(_ v: CGFloat) {
        for m in facades { m.emission.intensity = v }
        for m in nightGlowing { m.emission.intensity = v }
    }

    private(set) static var nightGlowing: [SCNMaterial] = []

    static func nightGlow(_ hex: UInt32) -> SCNMaterial {
        let m = SCNMaterial()
        m.diffuse.contents = UIColor(rgb: 0x444444)
        m.emission.contents = UIColor(rgb: hex)
        m.emission.intensity = 0
        m.lightingModel = .physicallyBased
        nightGlowing.append(m)
        return m
    }

    static func groundTexture(_ base: UInt32, noise: UInt32, lines: Bool = false) -> SCNMaterial {
        let key = "ground-\(base)-\(noise)-\(lines)"
        if let m = cache[key] { return m }
        let size = CGSize(width: 64, height: 64)
        var rng = SeededRandom(seed: UInt64(base))
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let g = ctx.cgContext
            g.setFillColor(UIColor(rgb: base).cgColor)
            g.fill(CGRect(origin: .zero, size: size))
            g.setFillColor(UIColor(rgb: noise).cgColor)
            for _ in 0..<220 {
                let x = Int(rng.next() % 64)
                let y = Int(rng.next() % 64)
                g.fill(CGRect(x: x, y: y, width: 1 + Int(rng.next() % 2), height: 1))
            }
            if lines {
                g.setFillColor(UIColor(rgb: 0x2A2A30).cgColor)
                g.fill(CGRect(x: 0, y: 0, width: 64, height: 2))
                g.fill(CGRect(x: 0, y: 0, width: 2, height: 64))
            }
        }
        let m = SCNMaterial()
        m.diffuse.contents = image
        m.diffuse.wrapS = .repeat
        m.diffuse.wrapT = .repeat
        m.diffuse.magnificationFilter = .nearest
        m.lightingModel = .physicallyBased
        m.roughness.contents = 0.95
        cache[key] = m
        return m
    }
}

extension UIColor {
    convenience init(rgb: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255,
                  blue: CGFloat(rgb & 0xFF) / 255, alpha: alpha)
    }
}

// MARK: - Векторы

extension SCNVector3 {
    static func + (a: SCNVector3, b: SCNVector3) -> SCNVector3 { SCNVector3(a.x + b.x, a.y + b.y, a.z + b.z) }
    static func - (a: SCNVector3, b: SCNVector3) -> SCNVector3 { SCNVector3(a.x - b.x, a.y - b.y, a.z - b.z) }
    static func * (a: SCNVector3, s: Float) -> SCNVector3 { SCNVector3(a.x * s, a.y * s, a.z * s) }
    var flatLength: Float { sqrt(x * x + z * z) }
    var length: Float { sqrt(x * x + y * y + z * z) }
    func flatDistance(to b: SCNVector3) -> Float { (self - b).flatLength }
    func lerp(_ b: SCNVector3, _ t: Float) -> SCNVector3 { self + (b - self) * t }
}

extension Float {
    func clamped(_ lo: Float, _ hi: Float) -> Float { Swift.min(Swift.max(self, lo), hi) }
    static func rand(_ a: Float, _ b: Float) -> Float { a < b ? Float.random(in: a...b) : a }
    func lerpTo(_ t: Float, _ f: Float) -> Float { self + (t - self) * f }
}

/// Угол к диапазону -π…π.
func wrapAngle(_ a: Float) -> Float {
    var v = a
    while v > .pi { v -= 2 * .pi }
    while v < -.pi { v += 2 * .pi }
    return v
}

// MARK: - Детали (кирпичики для всего мира)

enum Parts {
    static func box(_ w: CGFloat, _ h: CGFloat, _ l: CGFloat, _ m: SCNMaterial, chamfer: CGFloat = 0) -> SCNNode {
        let g = SCNBox(width: w, height: h, length: l, chamferRadius: chamfer)
        g.materials = [m]
        return SCNNode(geometry: g)
    }

    static func cyl(_ r: CGFloat, _ h: CGFloat, _ m: SCNMaterial) -> SCNNode {
        let g = SCNCylinder(radius: r, height: h)
        g.radialSegmentCount = 16
        g.materials = [m]
        return SCNNode(geometry: g)
    }

    static func sphere(_ r: CGFloat, _ m: SCNMaterial) -> SCNNode {
        let g = SCNSphere(radius: r)
        g.segmentCount = 16
        g.materials = [m]
        return SCNNode(geometry: g)
    }

    static func cone(_ r: CGFloat, _ h: CGFloat, _ m: SCNMaterial) -> SCNNode {
        let g = SCNCone(topRadius: 0, bottomRadius: r, height: h)
        g.radialSegmentCount = 14
        g.materials = [m]
        return SCNNode(geometry: g)
    }

    static func capsule(_ r: CGFloat, _ h: CGFloat, _ m: SCNMaterial) -> SCNNode {
        let g = SCNCapsule(capRadius: r, height: h)
        g.materials = [m]
        return SCNNode(geometry: g)
    }

    static func pyramid(_ w: CGFloat, _ h: CGFloat, _ l: CGFloat, _ m: SCNMaterial) -> SCNNode {
        let g = SCNPyramid(width: w, height: h, length: l)
        g.materials = [m]
        return SCNNode(geometry: g)
    }

    static func text(_ s: String, size: CGFloat, _ m: SCNMaterial) -> SCNNode {
        let t = SCNText(string: s, extrusionDepth: 0.2)
        t.font = UIFont(name: Fonts.main, size: size) ?? UIFont.boldSystemFont(ofSize: size)
        t.flatness = 0.3
        t.materials = [m]
        let n = SCNNode(geometry: t)
        let (minB, maxB) = n.boundingBox
        n.pivot = SCNMatrix4MakeTranslation((maxB.x - minB.x) / 2 + minB.x, minB.y, 0)
        return n
    }

    static func tree(seed: Int, autumn: Bool = false) -> SCNNode {
        let n = SCNNode()
        let trunk = cyl(0.18, 2.2, Mat.color(0x6B4A2B))
        trunk.position = SCNVector3(0, 1.1, 0)
        n.addChildNode(trunk)
        let greens: [UInt32] = autumn ? [0xE58A2E, 0xD8582B, 0xE8B23A] : [0x3F9F4A, 0x2E8A3C, 0x5FBF5A]
        let green = Mat.color(greens[seed % greens.count])
        if seed % 3 == 0 {
            let c = cone(1.3, 3.2, green)
            c.position = SCNVector3(0, 3.4, 0)
            n.addChildNode(c)
        } else {
            for i in 0..<3 {
                let s = sphere(CGFloat(1.0 - Double(i) * 0.2), green)
                s.position = SCNVector3(Float(i % 2) * 0.4 - 0.2, 2.6 + Float(i) * 0.6, Float(i) * 0.2 - 0.2)
                n.addChildNode(s)
            }
        }
        return n
    }

    static func streetLamp(glow: SCNMaterial) -> SCNNode {
        let n = SCNNode()
        let pole = cyl(0.07, 4.5, Mat.color(0x2A2A33, rough: 0.4, metal: 0.8))
        pole.position = SCNVector3(0, 2.25, 0)
        n.addChildNode(pole)
        let head = box(0.6, 0.15, 0.3, Mat.color(0x2A2A33, rough: 0.4, metal: 0.8))
        head.position = SCNVector3(0.25, 4.5, 0)
        n.addChildNode(head)
        let bulb = sphere(0.14, glow)
        bulb.position = SCNVector3(0.4, 4.38, 0)
        n.addChildNode(bulb)
        return n
    }
}

// MARK: - Небо и время суток

enum Sky {
    struct State {
        let top: UIColor
        let bottom: UIColor
        let sunColor: UIColor
        let sunIntensity: CGFloat
        let ambient: CGFloat
        let night: CGFloat
    }

    /// t: 0…1 (0 — полночь, 0.25 — рассвет, 0.5 — полдень, 0.75 — закат).
    static func state(at t: Float) -> State {
        let sunHeight = sin((t - 0.25) * 2 * .pi)
        let day = CGFloat(max(0, sunHeight))
        let dusk = CGFloat(max(0, 1 - abs(sunHeight) * 3))
        let night = CGFloat(max(0, -sunHeight)).clamped(0, 1)
        let dayTop = UIColor(rgb: 0x4AA8F0), dayBottom = UIColor(rgb: 0xCDEBFF)
        let duskTop = UIColor(rgb: 0x3A2E6B), duskBottom = UIColor(rgb: 0xFF9466)
        let nightTop = UIColor(rgb: 0x05061A), nightBottom = UIColor(rgb: 0x1A1440)
        var top = nightTop.mixed(with: dayTop, day)
        var bottom = nightBottom.mixed(with: dayBottom, day)
        top = top.mixed(with: duskTop, dusk * 0.6)
        bottom = bottom.mixed(with: duskBottom, dusk * 0.8)
        let sunColor = UIColor(rgb: 0xFFF2DA).mixed(with: UIColor(rgb: 0xFF8A4A), dusk)
        return State(top: top, bottom: bottom, sunColor: sunColor,
                     sunIntensity: 300 + 1500 * day, ambient: 120 + 500 * day + 80 * dusk, night: night)
    }

    static func gradient(_ top: UIColor, _ bottom: UIColor) -> UIImage {
        let size = CGSize(width: 8, height: 256)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let colors = [top.cgColor, bottom.cgColor] as CFArray
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                ctx.cgContext.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
        }
    }
}

// MARK: - Погода

enum Weather: Int, CaseIterable {
    case clear, cloudy, rain, fog, storm

    var title: String {
        switch self {
        case .clear: return "Ясно"
        case .cloudy: return "Облачно"
        case .rain: return "Дождь"
        case .fog: return "Туман"
        case .storm: return "Гроза"
        }
    }

    var icon: String {
        switch self {
        case .clear: return "☀️"
        case .cloudy: return "☁️"
        case .rain: return "🌧"
        case .fog: return "🌫"
        case .storm: return "⛈"
        }
    }

    static func rain() -> SCNParticleSystem {
        let p = SCNParticleSystem()
        p.birthRate = 1500
        p.particleLifeSpan = 1.2
        p.emitterShape = SCNBox(width: 60, height: 1, length: 60, chamferRadius: 0)
        p.birthLocation = .surface
        p.particleVelocity = 22
        p.emittingDirection = SCNVector3(0, -1, 0)
        p.particleSize = 0.03
        p.stretchFactor = 0.08
        p.particleColor = UIColor(white: 0.85, alpha: 0.6)
        p.blendMode = .alpha
        p.isAffectedByGravity = false
        return p
    }

    static func confetti() -> SCNParticleSystem {
        let p = SCNParticleSystem()
        p.birthRate = 300
        p.particleLifeSpan = 3
        p.emitterShape = SCNBox(width: 16, height: 1, length: 16, chamferRadius: 0)
        p.birthLocation = .surface
        p.particleVelocity = 4
        p.particleVelocityVariation = 3
        p.spreadingAngle = 60
        p.emittingDirection = SCNVector3(0, 1, 0)
        p.acceleration = SCNVector3(0, -3, 0)
        p.particleSize = 0.12
        p.particleColor = UIColor(rgb: 0xFF5FA8)
        p.particleColorVariation = SCNVector4(1, 0.5, 0.5, 0)
        p.particleAngularVelocity = 300
        p.particleAngularVelocityVariation = 200
        return p
    }
}
