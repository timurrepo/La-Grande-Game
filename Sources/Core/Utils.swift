//
//  Utils.swift
//  Слои, шрифты, математика, фигуры, текстуры, вибрация, навигация.
//

import SpriteKit
import UIKit

// MARK: - Слои отрисовки

enum Z {
    static let sky: CGFloat = -100
    static let farDecor: CGFloat = -80
    static let nearDecor: CGFloat = -60
    static let particles: CGFloat = -40
    static let items: CGFloat = 10
    static let hazards: CGFloat = 20
    static let companions: CGFloat = 28
    static let lumi: CGFloat = 30
    static let effects: CGFloat = 40
    static let darkness: CGFloat = 60
    static let hud: CGFloat = 100
    static let banner: CGFloat = 150
    static let overlay: CGFloat = 200
    static let modal: CGFloat = 300
}

// MARK: - Шрифты

enum Fonts {
    /// Встроенный шрифт Proxima Nova Semibold (файл Resources/Fonts, подключён через UIAppFonts).
    static let main = "ProximaNova-Semibold"
    static let title = main
    static let bold = main
    static let body = main
    static let regular = main
}

// MARK: - Математика

extension CGPoint {
    static func + (l: CGPoint, r: CGPoint) -> CGPoint { CGPoint(x: l.x + r.x, y: l.y + r.y) }
    static func - (l: CGPoint, r: CGPoint) -> CGPoint { CGPoint(x: l.x - r.x, y: l.y - r.y) }
    static func * (l: CGPoint, s: CGFloat) -> CGPoint { CGPoint(x: l.x * s, y: l.y * s) }

    var length: CGFloat { sqrt(x * x + y * y) }

    var normalized: CGPoint {
        let l = length
        return l > 0.0001 ? CGPoint(x: x / l, y: y / l) : CGPoint(x: 0, y: 1)
    }

    func distance(to p: CGPoint) -> CGFloat { (self - p).length }

    func lerp(to p: CGPoint, _ t: CGFloat) -> CGPoint {
        CGPoint(x: x + (p.x - x) * t, y: y + (p.y - y) * t)
    }
}

extension CGVector {
    init(angle: CGFloat, speed: CGFloat) {
        self.init(dx: cos(angle) * speed, dy: sin(angle) * speed)
    }
}

extension CGFloat {
    static func rand(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
        a < b ? CGFloat.random(in: a...b) : a
    }

    func clamped(_ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
        Swift.min(Swift.max(self, lo), hi)
    }

    func lerp(to target: CGFloat, _ f: CGFloat) -> CGFloat {
        self + (target - self) * f
    }
}

extension Double {
    static func rand(_ a: Double, _ b: Double) -> Double {
        a < b ? Double.random(in: a...b) : a
    }

    static func chance(_ p: Double) -> Bool {
        Double.random(in: 0..<1) < p
    }
}

/// Детерминированный генератор случайных чисел (для «сказок», которые не меняются при перечитывании).
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &+ 0x9E3779B97F4A7C15
    }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

// MARK: - Фигуры

enum Shapes {
    static func star(points: Int, outer: CGFloat, inner: CGFloat, rotation: CGFloat = .pi / 2) -> CGPath {
        let path = CGMutablePath()
        let total = points * 2
        for i in 0..<total {
            let r = i % 2 == 0 ? outer : inner
            let a = rotation + CGFloat(i) / CGFloat(total) * .pi * 2
            let p = CGPoint(x: cos(a) * r, y: sin(a) * r)
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        return path
    }

    static func heart(size: CGFloat) -> CGPath {
        let s = size / 2
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -s))
        path.addCurve(to: CGPoint(x: -s, y: s * 0.35),
                      control1: CGPoint(x: -s * 0.4, y: -s * 0.55),
                      control2: CGPoint(x: -s, y: -s * 0.1))
        path.addArc(center: CGPoint(x: -s * 0.5, y: s * 0.35), radius: s * 0.5,
                    startAngle: .pi, endAngle: 0, clockwise: true)
        path.addArc(center: CGPoint(x: s * 0.5, y: s * 0.35), radius: s * 0.5,
                    startAngle: .pi, endAngle: 0, clockwise: true)
        path.addCurve(to: CGPoint(x: 0, y: -s),
                      control1: CGPoint(x: s, y: -s * 0.1),
                      control2: CGPoint(x: s * 0.4, y: -s * 0.55))
        path.closeSubpath()
        return path
    }

    /// Пушистое облачко из нескольких кругов.
    static func cloud(width: CGFloat, height: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let r = height / 2
        path.addEllipse(in: CGRect(x: -width / 2, y: -r * 0.9, width: width, height: r * 1.3))
        path.addEllipse(in: CGRect(x: -width * 0.42, y: -r * 0.6, width: width * 0.45, height: height * 0.85))
        path.addEllipse(in: CGRect(x: -width * 0.1, y: -r * 0.5, width: width * 0.5, height: height))
        path.addEllipse(in: CGRect(x: width * 0.12, y: -r * 0.7, width: width * 0.36, height: height * 0.7))
        return path
    }

    static func smile(width: CGFloat, depth: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -width / 2, y: 0))
        path.addQuadCurve(to: CGPoint(x: width / 2, y: 0), control: CGPoint(x: 0, y: -depth))
        return path
    }

    static func arc(radius: CGFloat, from start: CGFloat, to end: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.addArc(center: .zero, radius: radius, startAngle: start, endAngle: end, clockwise: false)
        return path
    }
}

// MARK: - Текстуры (всё рисуется кодом)

enum TextureFactory {
    private static var cache: [String: SKTexture] = [:]

    private static func cached(_ key: String, _ make: () -> SKTexture) -> SKTexture {
        if let t = cache[key] { return t }
        let t = make()
        cache[key] = t
        return t
    }

    static var glow: SKTexture {
        cached("glow") {
            radial(size: 64, stops: [(0, 1), (0.3, 0.6), (1, 0)])
        }
    }

    static var softDot: SKTexture {
        cached("softDot") {
            radial(size: 32, stops: [(0, 1), (0.7, 0.9), (1, 0)])
        }
    }

    static var star: SKTexture {
        cached("star") {
            shapeTexture(size: 32) { ctx, s in
                ctx.addPath(Shapes.star(points: 5, outer: s * 0.48, inner: s * 0.2))
                ctx.fillPath()
            }
        }
    }

    static var heart: SKTexture {
        cached("heart") {
            shapeTexture(size: 32) { ctx, s in
                ctx.addPath(Shapes.heart(size: s * 0.8))
                ctx.fillPath()
            }
        }
    }

    static var square: SKTexture {
        cached("square") {
            shapeTexture(size: 16) { ctx, s in
                ctx.fill(CGRect(x: -s * 0.35, y: -s * 0.2, width: s * 0.7, height: s * 0.4))
            }
        }
    }

    /// Чёрный экран с прозрачной «дыркой» в центре — для события «Стемнело».
    static var spotlight: SKTexture {
        cached("spotlight") {
            let side: CGFloat = 256
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side))
            let image = renderer.image { ctx in
                let colors = [UIColor.black.withAlphaComponent(0).cgColor,
                              UIColor.black.withAlphaComponent(0.55).cgColor,
                              UIColor.black.withAlphaComponent(0.92).cgColor] as CFArray
                let space = CGColorSpaceCreateDeviceRGB()
                if let g = CGGradient(colorsSpace: space, colors: colors, locations: [0.0, 0.3, 0.55]) {
                    let c = CGPoint(x: side / 2, y: side / 2)
                    ctx.cgContext.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c,
                                                     endRadius: side / 2, options: [.drawsAfterEndLocation])
                }
            }
            return SKTexture(image: image)
        }
    }

    static func verticalGradient(top: SKColor, bottom: SKColor) -> SKTexture {
        let size = CGSize(width: 4, height: 256)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let colors = [top.cgColor, bottom.cgColor] as CFArray
            let space = CGColorSpaceCreateDeviceRGB()
            if let g = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) {
                ctx.cgContext.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
        }
        return SKTexture(image: image)
    }

    private static func radial(size: CGFloat, stops: [(CGFloat, CGFloat)]) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        let image = renderer.image { ctx in
            let colors = stops.map { UIColor.white.withAlphaComponent($0.1).cgColor } as CFArray
            let locations = stops.map { $0.0 }
            let space = CGColorSpaceCreateDeviceRGB()
            if let g = CGGradient(colorsSpace: space, colors: colors, locations: locations) {
                let c = CGPoint(x: size / 2, y: size / 2)
                ctx.cgContext.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c,
                                                 endRadius: size / 2, options: [])
            }
        }
        return SKTexture(image: image)
    }

    private static func shapeTexture(size: CGFloat, draw: (CGContext, CGFloat) -> Void) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        let image = renderer.image { ctx in
            let c = ctx.cgContext
            c.translateBy(x: size / 2, y: size / 2)
            c.scaleBy(x: 1, y: -1)
            c.setFillColor(UIColor.white.cgColor)
            draw(c, size)
        }
        return SKTexture(image: image)
    }
}

// MARK: - Текст

extension SKLabelNode {
    static func make(_ text: String,
                     size: CGFloat,
                     color: SKColor = Palette.text,
                     font: String = Fonts.bold) -> SKLabelNode {
        let label = SKLabelNode(fontNamed: font)
        label.text = text
        label.fontSize = size
        label.fontColor = color
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        return label
    }

    static func emoji(_ text: String, size: CGFloat) -> SKLabelNode {
        let label = SKLabelNode(fontNamed: Fonts.bold)
        label.text = text
        label.fontSize = size
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        return label
    }

    /// Многострочный текст с переносом по ширине (iOS 11+); на iOS 10 — одна строка.
    static func paragraph(_ text: String, size: CGFloat, width: CGFloat,
                          color: SKColor = Palette.text, font: String = Fonts.body) -> SKLabelNode {
        let label = make(text, size: size, color: color, font: font)
        if #available(iOS 11.0, *) {
            label.numberOfLines = 0
            label.preferredMaxLayoutWidth = width
            label.lineBreakMode = .byWordWrapping
        }
        return label
    }
}

// MARK: - Вибрация

enum Haptics {
    private static let lightGen = UIImpactFeedbackGenerator(style: .light)
    private static let mediumGen = UIImpactFeedbackGenerator(style: .medium)
    private static let notifyGen = UINotificationFeedbackGenerator()
    private static let selectionGen = UISelectionFeedbackGenerator()

    private static var enabled: Bool { Save.shared.hapticsOn }

    static func tap() { if enabled { selectionGen.selectionChanged() } }
    static func light() { if enabled { lightGen.impactOccurred() } }
    static func bump() { if enabled { mediumGen.impactOccurred() } }
    static func success() { if enabled { notifyGen.notificationOccurred(.success) } }
    static func warning() { if enabled { notifyGen.notificationOccurred(.warning) } }
}

// MARK: - Безопасная зона

enum SafeArea {
    static func insets(_ view: SKView?) -> UIEdgeInsets {
        if #available(iOS 11.0, *) {
            if let v = view, v.safeAreaInsets != .zero { return v.safeAreaInsets }
            if let window = view?.window ?? (UIApplication.shared.delegate?.window ?? nil) {
                return window.safeAreaInsets
            }
        }
        return .zero
    }
}

// MARK: - Навигация между сценами

enum SceneRouter {
    static func go(to scene: SKScene, from current: SKScene) {
        scene.scaleMode = .resizeFill
        current.view?.presentScene(scene, transition: .crossFade(withDuration: 0.4))
    }
}
