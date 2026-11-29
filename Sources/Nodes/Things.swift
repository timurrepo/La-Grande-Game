//
//  Things.swift
//  Всё, что летает навстречу Люми: огоньки, ключики, подарки, зверята в пузырях,
//  сонные тучки, кит Облакон и сама Серая Дрёма.
//

import SpriteKit

struct ThingContext {
    let lumiPosition: CGPoint
    let bounds: CGRect
    let magnetRadius: CGFloat
    let wind: CGFloat
}

/// Базовый класс для всего, что движется по миру.
class Thing: SKNode {
    var radius: CGFloat
    var isGone = false
    var velocity = CGVector.zero
    var scrollFactor: CGFloat = 1
    var age: TimeInterval = 0

    init(radius: CGFloat) {
        self.radius = radius * Layout.scale
        super.init()
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(dt: TimeInterval, scroll: CGFloat, ctx: ThingContext) {
        age += dt
        let d = CGFloat(dt)
        position.x += velocity.dx * d
        position.y += velocity.dy * d - scroll * scrollFactor
    }

    func isOutside(_ b: CGRect) -> Bool {
        position.y < b.minY - 160 * Layout.scale ||
        position.x < b.minX - 260 * Layout.scale ||
        position.x > b.maxX + 260 * Layout.scale
    }

    func vanish(pop: Bool = true) {
        isGone = true
        if pop {
            run(.sequence([.group([.scale(to: 1.6, duration: 0.15), .fadeOut(withDuration: 0.15)]), .removeFromParent()]))
        } else {
            removeFromParent()
        }
    }
}

// MARK: - Подбираемые предметы

final class Pickup: Thing {
    enum Kind {
        case orb(Int)
        case bigOrb
        case key
        case power(PowerKind)
        case friend(Friend)
        case gift
    }

    let kind: Kind
    private let visual = SKNode()

    init(kind: Kind, tint: SKColor) {
        self.kind = kind
        let r: CGFloat
        switch kind {
        case .orb: r = 11
        case .bigOrb: r = 26
        case .key: r = 18
        case .power: r = 22
        case .friend: r = 32
        case .gift: r = 24
        }
        super.init(radius: r)
        zPosition = Z.items
        addChild(visual)
        visual.setScale(Layout.scale)
        build(tint: tint)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    var isMagnetic: Bool {
        switch kind {
        case .orb, .bigOrb, .key: return true
        default: return false
        }
    }

    private func build(tint: SKColor) {
        switch kind {
        case .orb(let value):
            let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 40, height: 40))
            glow.color = tint
            glow.colorBlendFactor = 1
            glow.blendMode = Palette.glowBlend
            glow.alpha = Theme.isDark ? 0.9 : 0.75
            visual.addChild(glow)
            let core = SKShapeNode(circleOfRadius: value > 1 ? 7 : 5.5)
            core.fillColor = Theme.isDark ? .white : tint.mixed(with: .white, 0.5)
            core.strokeColor = tint
            core.lineWidth = 1.5
            visual.addChild(core)
            let pulse = SKAction.sequence([.scale(to: 1.15, duration: 0.5), .scale(to: 0.9, duration: 0.5)])
            glow.run(.repeatForever(pulse))

        case .bigOrb:
            let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 100, height: 100))
            glow.color = Palette.sun
            glow.colorBlendFactor = 1
            glow.blendMode = Palette.glowBlend
            visual.addChild(glow)
            let star = SKShapeNode(path: Shapes.star(points: 8, outer: 24, inner: 14))
            star.fillColor = Palette.sun
            star.strokeColor = .white
            star.lineWidth = 2
            visual.addChild(star)
            star.run(.repeatForever(.rotate(byAngle: .pi, duration: 3)))
            glow.run(.repeatForever(.sequence([.scale(to: 1.2, duration: 0.4), .scale(to: 1, duration: 0.4)])))

        case .key:
            let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 70, height: 70))
            glow.color = SKColor(hex: 0xFFE066)
            glow.colorBlendFactor = 1
            glow.blendMode = Palette.glowBlend
            visual.addChild(glow)
            let star = SKShapeNode(path: Shapes.star(points: 5, outer: 18, inner: 8))
            star.fillColor = SKColor(hex: 0xFFD84A)
            star.strokeColor = SKColor(hex: 0xC98A00)
            star.lineWidth = 2
            visual.addChild(star)
            let face = SKLabelNode.make("‿", size: 12, color: SKColor(hex: 0x7A4A00), font: Fonts.bold)
            face.position = CGPoint(x: 0, y: -3)
            star.addChild(face)
            star.run(.repeatForever(.sequence([.rotate(toAngle: 0.25, duration: 0.5), .rotate(toAngle: -0.25, duration: 0.5)])))

        case .power(let p):
            let bubble = SKShapeNode(circleOfRadius: 22)
            bubble.fillColor = p.color.withAlpha(0.25)
            bubble.strokeColor = p.color
            bubble.lineWidth = 3
            visual.addChild(bubble)
            let icon = SKLabelNode.emoji(p.emoji, size: 22)
            visual.addChild(icon)
            bubble.run(.repeatForever(.sequence([.scale(to: 1.12, duration: 0.4), .scale(to: 1, duration: 0.4)])))

        case .friend(let f):
            let bubble = SKShapeNode(circleOfRadius: 32)
            bubble.fillColor = SKColor(hex: 0xBFE6FF, alpha: 0.3)
            bubble.strokeColor = SKColor(hex: 0xBFE6FF)
            bubble.lineWidth = 3
            visual.addChild(bubble)
            let shine = SKShapeNode(ellipseOf: CGSize(width: 12, height: 7))
            shine.fillColor = SKColor(white: 1, alpha: 0.7)
            shine.lineWidth = 0
            shine.position = CGPoint(x: -14, y: 16)
            shine.zRotation = 0.6
            bubble.addChild(shine)
            let animal = SKLabelNode.emoji(f.emoji, size: 34)
            visual.addChild(animal)
            animal.run(.repeatForever(.sequence([.rotate(toAngle: 0.15, duration: 0.6), .rotate(toAngle: -0.15, duration: 0.6)])))
            let help = SKLabelNode.make("Помоги!", size: 11, color: Palette.text, font: Fonts.bold)
            help.position = CGPoint(x: 0, y: 44)
            visual.addChild(help)
            help.run(.repeatForever(.sequence([.fadeAlpha(to: 0.3, duration: 0.5), .fadeAlpha(to: 1, duration: 0.5)])))
            bubble.run(.repeatForever(.sequence([.scaleX(to: 1.06, y: 0.95, duration: 0.5), .scaleX(to: 0.95, y: 1.06, duration: 0.5)])))

        case .gift:
            let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 80, height: 80))
            glow.color = Palette.pink
            glow.colorBlendFactor = 1
            glow.blendMode = Palette.glowBlend
            visual.addChild(glow)
            let box = SKLabelNode.emoji("🎁", size: 36)
            visual.addChild(box)
            box.run(.repeatForever(.sequence([.rotate(toAngle: 0.2, duration: 0.3), .rotate(toAngle: -0.2, duration: 0.3)])))
        }
    }

    override func update(dt: TimeInterval, scroll: CGFloat, ctx: ThingContext) {
        let toLumi = ctx.lumiPosition - position
        let dist = toLumi.length
        let attract: CGFloat
        switch kind {
        case .orb, .bigOrb, .key: attract = ctx.magnetRadius
        case .power, .gift: attract = 60 * Layout.scale
        case .friend: attract = 0
        }
        if dist < attract && dist > 1 {
            let dir = toLumi.normalized
            let pull = 700 * Layout.scale
            let f = min(1, CGFloat(dt) * 7)
            velocity.dx = velocity.dx.lerp(to: dir.x * pull, f)
            velocity.dy = velocity.dy.lerp(to: dir.y * pull + scroll / CGFloat(max(dt, 0.001)), f)
        } else {
            velocity.dx = velocity.dx.lerp(to: ctx.wind * 0.3, 0.05)
        }
        if case .friend = kind {
            position.x += sin(CGFloat(age) * 1.5) * 0.4 * Layout.scale
        }
        super.update(dt: dt, scroll: scroll, ctx: ctx)
    }
}

// MARK: - Сонные тучки

final class Hazard: Thing {
    enum Kind {
        case cloud, bigCloud, drifter, spinner, drop
    }

    let kind: Kind
    private let visual = SKNode()
    private var spinnerArms: [SKNode] = []
    private var originX: CGFloat = 0
    private var phase: CGFloat = CGFloat.random(in: 0...(2 * CGFloat.pi))

    init(kind: Kind, tint: SKColor) {
        self.kind = kind
        let r: CGFloat
        switch kind {
        case .cloud: r = 24
        case .bigCloud: r = 38
        case .drifter: r = 22
        case .spinner: r = 16
        case .drop: r = 10
        }
        super.init(radius: r)
        zPosition = Z.hazards
        addChild(visual)
        visual.setScale(Layout.scale)
        build(tint: tint)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Серо-сиреневый цвет тучек с лёгким оттенком мира.
    static func cloudColor(tint: SKColor) -> SKColor {
        let base = Theme.isDark ? SKColor(hex: 0x6E6A8E) : SKColor(hex: 0xA7A3BD)
        return base.mixed(with: tint, 0.15)
    }

    private func makeSleepyCloud(width: CGFloat, height: CGFloat, tint: SKColor) -> SKNode {
        let node = SKNode()
        let color = Hazard.cloudColor(tint: tint)
        let shadow = SKShapeNode(path: Shapes.cloud(width: width, height: height))
        shadow.fillColor = Palette.shadow
        shadow.lineWidth = 0
        shadow.position = CGPoint(x: 0, y: -4)
        node.addChild(shadow)
        let cloud = SKShapeNode(path: Shapes.cloud(width: width, height: height))
        cloud.fillColor = color
        cloud.lineWidth = 0
        node.addChild(cloud)

        let eyeY = height * 0.05
        for side in [-1.0, 1.0] as [CGFloat] {
            let eye = SKShapeNode(path: Shapes.smile(width: width * 0.12, depth: -height * 0.06))
            eye.strokeColor = SKColor(hex: 0x3C3858)
            eye.lineWidth = 2
            eye.lineCap = .round
            eye.position = CGPoint(x: side * width * 0.14, y: eyeY)
            node.addChild(eye)
        }
        let mouth = SKShapeNode(ellipseOf: CGSize(width: width * 0.07, height: height * 0.1))
        mouth.fillColor = SKColor(hex: 0x3C3858)
        mouth.lineWidth = 0
        mouth.position = CGPoint(x: 0, y: -height * 0.18)
        node.addChild(mouth)
        mouth.run(.repeatForever(.sequence([.scaleY(to: 1.6, duration: 1.0), .scaleY(to: 0.8, duration: 1.0)])))

        let z = SKLabelNode.make("z", size: height * 0.35, color: SKColor(hex: 0x3C3858, alpha: 0.6), font: Fonts.title)
        z.position = CGPoint(x: width * 0.42, y: height * 0.45)
        node.addChild(z)
        z.run(.repeatForever(.sequence([
            .group([.moveBy(x: 6, y: 12, duration: 1.2), .fadeOut(withDuration: 1.2)]),
            .moveBy(x: -6, y: -12, duration: 0),
            .fadeIn(withDuration: 0)
        ])))
        return node
    }

    private func build(tint: SKColor) {
        let wobble = SKNode()
        visual.addChild(wobble)
        switch kind {
        case .cloud:
            wobble.addChild(makeSleepyCloud(width: 64, height: 40, tint: tint))
        case .bigCloud:
            wobble.addChild(makeSleepyCloud(width: 100, height: 62, tint: tint))
        case .drifter:
            wobble.addChild(makeSleepyCloud(width: 58, height: 36, tint: tint))
        case .spinner:
            let center = makeSleepyCloud(width: 40, height: 26, tint: tint)
            wobble.addChild(center)
            for i in 0..<3 {
                let arm = SKNode()
                let puff = SKShapeNode(circleOfRadius: 11)
                puff.fillColor = Hazard.cloudColor(tint: tint)
                puff.lineWidth = 0
                puff.position = CGPoint(x: 52, y: 0)
                arm.addChild(puff)
                arm.zRotation = CGFloat(i) * 2 * .pi / 3
                wobble.addChild(arm)
                spinnerArms.append(arm)
            }
        case .drop:
            let drop = SKShapeNode(ellipseOf: CGSize(width: 14, height: 20))
            drop.fillColor = Hazard.cloudColor(tint: tint)
            drop.lineWidth = 0
            wobble.addChild(drop)
            let eye = SKLabelNode.make("ᵕ ᵕ", size: 8, color: SKColor(hex: 0x3C3858), font: Fonts.bold)
            eye.position = CGPoint(x: 0, y: 1)
            drop.addChild(eye)
        }
        wobble.run(.repeatForever(.sequence([.scaleX(to: 1.04, y: 0.97, duration: 0.8),
                                             .scaleX(to: 0.97, y: 1.03, duration: 0.8)])))
    }

    func setOrigin(_ x: CGFloat) {
        originX = x
    }

    override func update(dt: TimeInterval, scroll: CGFloat, ctx: ThingContext) {
        let t = CGFloat(age)
        switch kind {
        case .drifter:
            position.x = originX + sin(t * 1.4 + phase) * 70 * Layout.scale
        case .spinner:
            for arm in spinnerArms { arm.zRotation += CGFloat(dt) * 1.6 }
        case .cloud, .bigCloud:
            position.x += sin(t * 0.8 + phase) * 0.25 * Layout.scale
        case .drop:
            break
        }
        position.x += ctx.wind * CGFloat(dt) * 0.4
        super.update(dt: dt, scroll: scroll, ctx: ctx)
    }

    /// Проверка столкновения с учётом «рук» вертушки.
    func hits(_ point: CGPoint, radius r: CGFloat) -> Bool {
        if point.distance(to: position) < self.radius + r { return true }
        if kind == .spinner {
            for arm in spinnerArms {
                let a = arm.zRotation
                let p = CGPoint(x: position.x + cos(a) * 52 * Layout.scale,
                                y: position.y + sin(a) * 52 * Layout.scale)
                if point.distance(to: p) < 11 * Layout.scale + r { return true }
            }
        }
        return false
    }

    func calmDown() {
        isGone = true
        run(.sequence([
            .group([.fadeOut(withDuration: 0.4), .scale(to: 0.3, duration: 0.4), .moveBy(x: 0, y: 30, duration: 0.4)]),
            .removeFromParent()
        ]))
    }
}

// MARK: - Серая Дрёма

final class Drema: SKNode {
    private let body = SKShapeNode()
    private let cheeks = SKNode()
    private let leftEye = SKShapeNode()
    private let rightEye = SKShapeNode()
    private let mouth = SKShapeNode()
    private let content = SKNode()
    private var time: TimeInterval = 0
    private(set) var hasArrived = false
    private(set) var isLaughing = false
    var dropTimer: TimeInterval = 2.5
    let playful: Bool
    var radius: CGFloat { 70 * Layout.scale }

    init(playful: Bool) {
        self.playful = playful
        super.init()
        zPosition = Z.hazards + 2
        addChild(content)
        content.setScale(Layout.scale)
        build()
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func build() {
        let path = Shapes.cloud(width: 190, height: 110)
        let shadow = SKShapeNode(path: path)
        shadow.fillColor = Palette.shadow
        shadow.lineWidth = 0
        shadow.position = CGPoint(x: 0, y: -8)
        content.addChild(shadow)

        body.path = path
        body.fillColor = Theme.isDark ? SKColor(hex: 0x5C5878) : SKColor(hex: 0x9590AE)
        body.strokeColor = SKColor(white: 1, alpha: 0.25)
        body.lineWidth = 3
        content.addChild(body)

        for (eye, side) in [(leftEye, -1.0), (rightEye, 1.0)] as [(SKShapeNode, CGFloat)] {
            eye.path = Shapes.smile(width: 22, depth: playful ? 8 : -6)
            eye.strokeColor = SKColor(hex: 0x2E2A45)
            eye.lineWidth = 4
            eye.lineCap = .round
            eye.position = CGPoint(x: side * 30, y: 8)
            content.addChild(eye)
        }

        mouth.path = playful ? Shapes.smile(width: 26, depth: 10) : Shapes.smile(width: 26, depth: -6)
        mouth.strokeColor = SKColor(hex: 0x2E2A45)
        mouth.lineWidth = 4
        mouth.lineCap = .round
        mouth.position = CGPoint(x: 0, y: -22)
        content.addChild(mouth)

        for side in [-1.0, 1.0] as [CGFloat] {
            let cheek = SKShapeNode(ellipseOf: CGSize(width: 18, height: 10))
            cheek.fillColor = SKColor(hex: 0xFF8FB0, alpha: 0.8)
            cheek.lineWidth = 0
            cheek.position = CGPoint(x: side * 52, y: -12)
            cheeks.addChild(cheek)
        }
        cheeks.alpha = playful ? 0.6 : 0
        content.addChild(cheeks)

        content.run(.repeatForever(.sequence([.scaleX(to: Layout.scale * 1.04, y: Layout.scale * 0.96, duration: 1.1),
                                              .scaleX(to: Layout.scale * 0.97, y: Layout.scale * 1.03, duration: 1.1)])))
    }

    func update(dt: TimeInterval, bounds: CGRect) {
        time += dt
        let restY = bounds.maxY - 170 * Layout.scale
        if !hasArrived {
            position.y -= 140 * Layout.scale * CGFloat(dt)
            if position.y <= restY {
                position.y = restY
                hasArrived = true
            }
            return
        }
        guard !isLaughing else { return }
        position.x = bounds.midX + sin(CGFloat(time) * 0.6) * bounds.width * 0.25
        position.y = restY + sin(CGFloat(time) * 1.3) * 10 * Layout.scale
    }

    /// Ключик попал — Дрёма хихикает чуть-чуть.
    func giggle(progress: Int) {
        cheeks.alpha = min(1, 0.3 + CGFloat(progress) * 0.3)
        let pinkness = CGFloat(progress) / 3
        let grey = Theme.isDark ? SKColor(hex: 0x5C5878) : SKColor(hex: 0x9590AE)
        body.fillColor = grey.mixed(with: SKColor(hex: 0xFF9ACB), pinkness * 0.7)
        content.run(.sequence([.rotate(byAngle: 0.15, duration: 0.08), .rotate(byAngle: -0.3, duration: 0.12),
                               .rotate(byAngle: 0.15, duration: 0.08)]))
        leftEye.path = Shapes.smile(width: 22, depth: 8)
        rightEye.path = Shapes.smile(width: 22, depth: 8)
    }

    /// Три ключика — Дрёма смеётся, становится розовой и улетает.
    func laughAndLeave(completion: @escaping () -> Void) {
        isLaughing = true
        body.fillColor = SKColor(hex: 0xFFB3D9)
        mouth.path = CGPath(ellipseIn: CGRect(x: -14, y: -14, width: 28, height: 20), transform: nil)
        mouth.fillColor = SKColor(hex: 0xC2185B)
        cheeks.alpha = 1
        let laugh = SKLabelNode.make("Ха-ха-ха!", size: 26, color: Palette.berry, font: Fonts.title)
        laugh.position = CGPoint(x: 0, y: 90)
        content.addChild(laugh)
        laugh.run(.repeatForever(.sequence([.scale(to: 1.2, duration: 0.15), .scale(to: 1, duration: 0.15)])))
        run(.sequence([
            .repeat(.sequence([.moveBy(x: 0, y: 8, duration: 0.1), .moveBy(x: 0, y: -8, duration: 0.1)]), count: 6),
            .group([.moveBy(x: 0, y: 500 * Layout.scale, duration: 1.2), .fadeOut(withDuration: 1.2)]),
            .run(completion),
            .removeFromParent()
        ]))
    }
}

// MARK: - Кит Облакон

final class Whale: Thing {
    private(set) var gaveRide = false
    private let label = SKLabelNode.emoji("🐋", size: 110)

    init(fromLeft: Bool, y: CGFloat, bounds: CGRect) {
        super.init(radius: 50)
        zPosition = Z.items + 1
        label.fontSize = 110 * Layout.scale
        label.xScale = fromLeft ? -1 : 1
        addChild(label)
        let speech = SKLabelNode.make("Садись, прокачу!", size: 13 * Layout.scale, color: Palette.text, font: Fonts.bold)
        speech.position = CGPoint(x: 0, y: 70 * Layout.scale)
        addChild(speech)
        position = CGPoint(x: fromLeft ? bounds.minX - 120 * Layout.scale : bounds.maxX + 120 * Layout.scale, y: y)
        velocity = CGVector(dx: (fromLeft ? 1 : -1) * 120 * Layout.scale, dy: 0)
        scrollFactor = 0.15
        label.run(.repeatForever(.sequence([.moveBy(x: 0, y: 8, duration: 0.7), .moveBy(x: 0, y: -8, duration: 0.7)])))
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func giveRide() {
        gaveRide = true
        let heart = SKLabelNode.emoji("💙", size: 40 * Layout.scale)
        heart.position = CGPoint(x: 0, y: 40 * Layout.scale)
        addChild(heart)
        heart.run(.sequence([.group([.moveBy(x: 0, y: 60, duration: 0.8), .fadeOut(withDuration: 0.8)]), .removeFromParent()]))
    }

    override func isOutside(_ b: CGRect) -> Bool {
        (velocity.dx > 0 && position.x > b.maxX + 200 * Layout.scale) ||
        (velocity.dx < 0 && position.x < b.minX - 200 * Layout.scale)
    }
}

// MARK: - Зверята из парада (просто для красоты)

final class Parader: Thing {
    init(emoji: String, fromLeft: Bool, y: CGFloat, bounds: CGRect) {
        super.init(radius: 20)
        zPosition = Z.items - 1
        let label = SKLabelNode.emoji(emoji, size: 38 * Layout.scale)
        label.xScale = fromLeft ? -1 : 1
        addChild(label)
        position = CGPoint(x: fromLeft ? bounds.minX - 40 : bounds.maxX + 40, y: y)
        velocity = CGVector(dx: (fromLeft ? 1 : -1) * CGFloat.rand(130, 190) * Layout.scale, dy: 0)
        scrollFactor = 0.2
        label.run(.repeatForever(.sequence([.moveBy(x: 0, y: 14, duration: 0.25), .moveBy(x: 0, y: -14, duration: 0.25)])))
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func isOutside(_ b: CGRect) -> Bool {
        (velocity.dx > 0 && position.x > b.maxX + 80) || (velocity.dx < 0 && position.x < b.minX - 80)
    }
}
