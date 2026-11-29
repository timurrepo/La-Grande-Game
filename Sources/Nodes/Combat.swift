//
//  Combat.swift
//  Всё боевое: снаряды, Зевуны (7 видов), метеориты, лазерные ворота,
//  искры, бонусы, пузыри с союзниками и боссы с разными атаками.
//

import SpriteKit

struct ThingContext {
    let lumiPosition: CGPoint
    let bounds: CGRect
    let magnetRadius: CGFloat
}

struct Shot {
    let origin: CGPoint
    let velocity: CGVector
    let big: Bool
}

/// Базовый класс для всего, что летит по экрану вместе с миром.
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
        position.y < b.minY - 120 * Layout.scale ||
        position.y > b.maxY + 600 * Layout.scale ||
        position.x < b.minX - 220 * Layout.scale ||
        position.x > b.maxX + 220 * Layout.scale
    }

    func vanish(pop: Bool = true) {
        isGone = true
        if pop {
            run(.sequence([.group([.scale(to: 1.5, duration: 0.12), .fadeOut(withDuration: 0.12)]), .removeFromParent()]))
        } else {
            removeFromParent()
        }
    }
}

// MARK: - Снаряды

final class Bullet: SKNode {
    let isPlayer: Bool
    var velocity: CGVector
    let damage: CGFloat
    let radius: CGFloat
    var pierceLeft: Int
    var hitIDs = Set<ObjectIdentifier>()
    var grazed = false
    var dead = false

    init(isPlayer: Bool, velocity: CGVector, damage: CGFloat, radius: CGFloat, color: SKColor, size: CGSize, pierce: Int = 0) {
        self.isPlayer = isPlayer
        self.velocity = velocity
        self.damage = damage
        self.radius = radius * Layout.scale
        self.pierceLeft = pierce
        super.init()
        zPosition = Z.items + 3
        let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: size.width * Layout.scale, height: size.height * Layout.scale))
        glow.color = color
        glow.colorBlendFactor = 1
        glow.blendMode = Palette.glowBlend
        addChild(glow)
        let core = SKSpriteNode(texture: TextureFactory.softDot,
                                size: CGSize(width: size.width * 0.35 * Layout.scale, height: size.height * 0.45 * Layout.scale))
        core.color = .white
        core.colorBlendFactor = 1
        addChild(core)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    static func player(angle: CGFloat, damage: CGFloat, color: SKColor, pierce: Int) -> Bullet {
        let b = Bullet(isPlayer: true, velocity: CGVector(angle: angle, speed: 1000 * Layout.scale), damage: damage,
                       radius: 7, color: color, size: CGSize(width: 16, height: 38), pierce: pierce)
        b.zRotation = angle - .pi / 2
        return b
    }

    static func enemy(velocity: CGVector, big: Bool) -> Bullet {
        Bullet(isPlayer: false, velocity: velocity, damage: 1, radius: big ? 12 : 7,
               color: big ? SKColor(hex: 0xC04CFF) : SKColor(hex: 0xFF4FA3),
               size: big ? CGSize(width: 44, height: 44) : CGSize(width: 26, height: 26))
    }

    func update(dt: TimeInterval) {
        position.x += velocity.dx * CGFloat(dt)
        position.y += velocity.dy * CGFloat(dt)
    }

    func isOutside(_ b: CGRect) -> Bool {
        position.x < b.minX - 40 || position.x > b.maxX + 40 || position.y < b.minY - 40 || position.y > b.maxY + 60
    }
}

// MARK: - Зевуны

enum EnemyKind {
    case zevun, shatun, plevun, taran, bronya, mini, golden
}

final class Enemy: Thing {
    let kind: EnemyKind
    let maxHP: CGFloat
    private(set) var hp: CGFloat
    let scoreValue: Int
    let sparkValue: Int
    let color: SKColor
    private let body = SKShapeNode()
    private let content = SKNode()
    private var hpFill: SKSpriteNode?
    private var fireTimer: TimeInterval
    private let fireInterval: TimeInterval
    private let bulletSpeed: CGFloat
    private let moveSpeed: CGFloat
    var originX: CGFloat = 0
    var phase: CGFloat = CGFloat.random(in: 0...(2 * CGFloat.pi))
    private var dash: CGVector?
    private var flashing = false

    init(kind: EnemyKind, difficulty: CGFloat) {
        self.kind = kind
        let r: CGFloat
        let hpBase: CGFloat
        let speed: CGFloat
        let fire: TimeInterval
        let c: SKColor
        let score: Int
        let sparks: Int
        switch kind {
        case .zevun: r = 20; hpBase = 2; speed = 150; fire = 0; c = SKColor(hex: 0x8C7BFF); score = 10; sparks = 2
        case .shatun: r = 18; hpBase = 2; speed = 170; fire = 0; c = SKColor(hex: 0xFF9A3C); score = 15; sparks = 2
        case .plevun: r = 22; hpBase = 4; speed = 110; fire = 1.6; c = SKColor(hex: 0xFF4FA3); score = 30; sparks = 3
        case .taran: r = 17; hpBase = 2; speed = 130; fire = 0; c = SKColor(hex: 0xFF5050); score = 25; sparks = 2
        case .bronya: r = 32; hpBase = 12; speed = 70; fire = 3.0; c = SKColor(hex: 0x4FD08A); score = 70; sparks = 6
        case .mini: r = 11; hpBase = 1; speed = 220; fire = 0; c = SKColor(hex: 0xB79CFF); score = 5; sparks = 1
        case .golden: r = 22; hpBase = 10; speed = 120; fire = 0; c = SKColor(hex: 0xFFD23C); score = 300; sparks = 40
        }
        let hpValue = (hpBase * difficulty).rounded(.up)
        maxHP = hpValue
        hp = hpValue
        scoreValue = score
        sparkValue = sparks
        color = c
        fireInterval = fire
        fireTimer = fire * Double.rand(0.4, 1)
        bulletSpeed = (230 + (difficulty - 1) * 30) * Layout.scale
        moveSpeed = speed * (1 + (difficulty - 1) * 0.08) * Layout.scale
        super.init(radius: r)
        zPosition = Z.hazards
        addChild(content)
        content.setScale(Layout.scale)
        build(radius: r)
        if hpValue >= 8 { addHPBar(radius: r) }
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func build(radius r: CGFloat) {
        switch kind {
        case .taran:
            body.path = Shapes.star(points: 3, outer: r * 1.25, inner: r * 0.8, rotation: -.pi / 2)
        case .bronya:
            body.path = Shapes.star(points: 8, outer: r * 1.1, inner: r * 0.88)
        case .shatun:
            body.path = CGPath(roundedRect: CGRect(x: -r, y: -r * 0.85, width: r * 2, height: r * 1.7),
                               cornerWidth: r * 0.6, cornerHeight: r * 0.6, transform: nil)
        default:
            body.path = CGPath(ellipseIn: CGRect(x: -r, y: -r * 0.9, width: r * 2, height: r * 1.85), transform: nil)
        }
        body.fillColor = color
        body.strokeColor = color.mixed(with: .black, 0.35)
        body.lineWidth = 3
        content.addChild(body)

        // Сонно-сердитая мордочка
        let ink = SKColor(hex: 0x24183F)
        for side in [-1.0, 1.0] as [CGFloat] {
            let lid = SKShapeNode()
            let p = CGMutablePath()
            p.move(to: CGPoint(x: side * r * 0.55, y: r * 0.28))
            p.addLine(to: CGPoint(x: side * r * 0.12, y: r * 0.12))
            lid.path = p
            lid.strokeColor = ink
            lid.lineWidth = 3
            lid.lineCap = .round
            content.addChild(lid)
            let eye = SKShapeNode(ellipseOf: CGSize(width: r * 0.28, height: r * 0.16))
            eye.fillColor = .white
            eye.strokeColor = ink
            eye.lineWidth = 1.5
            eye.position = CGPoint(x: side * r * 0.32, y: r * 0.05)
            let pupil = SKShapeNode(circleOfRadius: r * 0.06)
            pupil.fillColor = ink
            pupil.lineWidth = 0
            eye.addChild(pupil)
            content.addChild(eye)
        }
        let mouth = SKShapeNode(ellipseOf: CGSize(width: r * 0.45, height: r * 0.35))
        mouth.fillColor = SKColor(hex: 0x3A1030)
        mouth.lineWidth = 0
        mouth.position = CGPoint(x: 0, y: -r * 0.4)
        content.addChild(mouth)
        mouth.run(.repeatForever(.sequence([.scaleY(to: 1.5, duration: 0.6), .scaleY(to: 0.6, duration: 0.6)])))

        switch kind {
        case .golden:
            let crown = SKLabelNode.emoji("👑", size: r * 0.9)
            crown.position = CGPoint(x: 0, y: r * 1.05)
            content.addChild(crown)
            let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: r * 5, height: r * 5))
            glow.color = color
            glow.colorBlendFactor = 1
            glow.blendMode = Palette.glowBlend
            glow.zPosition = -1
            content.addChild(glow)
        case .plevun:
            let cap = SKLabelNode.emoji("💤", size: r * 0.8)
            cap.position = CGPoint(x: r * 0.8, y: r * 0.9)
            content.addChild(cap)
        case .bronya:
            let helm = SKLabelNode.emoji("⛑", size: r)
            helm.position = CGPoint(x: 0, y: r * 0.9)
            content.addChild(helm)
        default:
            break
        }
        content.run(.repeatForever(.sequence([.scaleX(to: Layout.scale * 1.06, y: Layout.scale * 0.95, duration: 0.4),
                                              .scaleX(to: Layout.scale * 0.96, y: Layout.scale * 1.05, duration: 0.4)])))
    }

    private func addHPBar(radius r: CGFloat) {
        let w = r * 2
        let bg = SKSpriteNode(color: SKColor(white: 0, alpha: 0.4), size: CGSize(width: w, height: 5))
        bg.position = CGPoint(x: 0, y: r + 12)
        let fill = SKSpriteNode(color: Palette.mint, size: CGSize(width: w, height: 5))
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: -w / 2, y: 0)
        bg.addChild(fill)
        content.addChild(bg)
        hpFill = fill
    }

    /// Поведение врага. Возвращает выстрелы.
    func think(dt: TimeInterval, lumi: CGPoint, bounds: CGRect) -> [Shot] {
        let t = CGFloat(age)
        let d = CGFloat(dt)
        var shots: [Shot] = []
        let onScreen = position.y < bounds.maxY - 20 && position.y > bounds.minY + 80
        switch kind {
        case .zevun:
            velocity = CGVector(dx: 0, dy: -moveSpeed * 0.4)
            position.x = originX + sin(t * 2 + phase) * 26 * Layout.scale
        case .shatun:
            velocity = CGVector(dx: 0, dy: -moveSpeed * 0.4)
            position.x = originX + sin(t * 3 + phase) * 90 * Layout.scale
        case .plevun:
            let stopY = bounds.minY + bounds.height * 0.72
            if age < 7 {
                velocity = CGVector(dx: 0, dy: position.y > stopY ? -moveSpeed * 0.6 : 0)
                position.x = originX + sin(t * 1.4 + phase) * 60 * Layout.scale
                if onScreen && tickFire(dt) {
                    let dir = (lumi - position).normalized
                    shots.append(Shot(origin: position, velocity: CGVector(dx: dir.x * bulletSpeed, dy: dir.y * bulletSpeed), big: false))
                }
            } else {
                velocity = CGVector(dx: 0, dy: -moveSpeed)
            }
        case .taran:
            if let v = dash {
                velocity = v
            } else {
                velocity = CGVector(dx: 0, dy: -moveSpeed * 0.3)
                content.zRotation = sin(t * 30) * 0.08
                if age > 1.1 && onScreen {
                    let dir = (lumi - position).normalized
                    let sp = moveSpeed * 3.4
                    dash = CGVector(dx: dir.x * sp, dy: dir.y * sp)
                    body.strokeColor = .white
                    content.zRotation = atan2(dir.y, dir.x) + .pi / 2
                }
            }
        case .bronya:
            velocity = CGVector(dx: 0, dy: -moveSpeed * 0.5)
            body.zRotation += d * 0.8
            if onScreen && tickFire(dt) {
                for i in -1...1 {
                    let a = -CGFloat.pi / 2 + CGFloat(i) * 0.3
                    shots.append(Shot(origin: position, velocity: CGVector(angle: a, speed: bulletSpeed * 0.7), big: true))
                }
            }
        case .mini:
            if let v = dash {
                velocity = v
            } else {
                velocity = CGVector(dx: 0, dy: -moveSpeed * 0.7)
                position.x = originX + sin(t * 5 + phase) * 16 * Layout.scale
            }
        case .golden:
            // Убегает зигзагами — его нужно успеть догнать
            velocity = CGVector(dx: cos(t * 2.2 + phase) * moveSpeed * 1.6, dy: age < 1.5 ? -moveSpeed * 0.5 : moveSpeed * 0.25)
            if position.x < bounds.minX + 30 * Layout.scale { phase += .pi }
            if position.x > bounds.maxX - 30 * Layout.scale { phase += .pi }
        }
        return shots
    }

    func setDash(_ v: CGVector) { dash = v }

    private func tickFire(_ dt: TimeInterval) -> Bool {
        guard fireInterval > 0 else { return false }
        fireTimer -= dt
        if fireTimer <= 0 {
            fireTimer = fireInterval
            return true
        }
        return false
    }

    /// true — враг повержен.
    func applyDamage(_ amount: CGFloat) -> Bool {
        hp -= amount
        hpFill?.xScale = max(0, hp / maxHP)
        if !flashing {
            flashing = true
            body.fillColor = .white
            run(.sequence([.wait(forDuration: 0.05), .run { [weak self] in
                guard let self = self else { return }
                self.body.fillColor = self.color
                self.flashing = false
            }]))
        }
        return hp <= 0
    }
}

// MARK: - Метеорит (неразрушимый)

final class Meteor: Thing {
    init(at x: CGFloat, top: CGFloat) {
        super.init(radius: 26)
        zPosition = Z.hazards + 1
        position = CGPoint(x: x, y: top)
        let s = Layout.scale
        let fire = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 90 * s, height: 130 * s))
        fire.color = SKColor(hex: 0xFF7A2E)
        fire.colorBlendFactor = 1
        fire.blendMode = Palette.glowBlend
        fire.position = CGPoint(x: 0, y: 30 * s)
        addChild(fire)
        let rock = SKShapeNode(path: Shapes.star(points: 7, outer: 28 * s, inner: 22 * s))
        rock.fillColor = SKColor(hex: 0x6B4A3A)
        rock.strokeColor = SKColor(hex: 0x3A2418)
        rock.lineWidth = 3
        addChild(rock)
        rock.run(.repeatForever(.rotate(byAngle: .pi, duration: 0.8)))
        velocity = CGVector(dx: CGFloat.rand(-40, 40) * s, dy: -420 * s)
        scrollFactor = 0.3
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

// MARK: - Лазерные ворота

final class LaserGate: SKNode {
    let y: CGFloat
    private(set) var active = false
    private(set) var finished = false
    private let beam: SKSpriteNode
    private let warn: SKSpriteNode

    init(y: CGFloat, width: CGFloat, delay: TimeInterval) {
        self.y = y
        beam = SKSpriteNode(color: SKColor(hex: 0xFF3B6B), size: CGSize(width: width, height: 16 * Layout.scale))
        warn = SKSpriteNode(color: SKColor(hex: 0xFF3B6B, alpha: 0.5), size: CGSize(width: width, height: 3 * Layout.scale))
        super.init()
        zPosition = Z.hazards + 3
        position = CGPoint(x: width / 2, y: y)
        beam.isHidden = true
        beam.blendMode = Palette.glowBlend
        addChild(beam)
        addChild(warn)
        let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: width, height: 60 * Layout.scale))
        glow.color = SKColor(hex: 0xFF3B6B)
        glow.colorBlendFactor = 1
        glow.blendMode = Palette.glowBlend
        beam.addChild(glow)
        warn.run(.repeatForever(.sequence([.fadeAlpha(to: 0.1, duration: 0.12), .fadeAlpha(to: 1, duration: 0.12)])))
        run(.sequence([
            .wait(forDuration: delay + 1.1),
            .run { [weak self] in
                self?.warn.isHidden = true
                self?.beam.isHidden = false
                self?.active = true
            },
            .wait(forDuration: 0.9),
            .run { [weak self] in
                self?.active = false
                self?.finished = true
            },
            .fadeOut(withDuration: 0.2),
            .removeFromParent()
        ]))
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func hits(_ p: CGPoint, radius r: CGFloat) -> Bool {
        active && abs(p.y - y) < 8 * Layout.scale + r * 0.6
    }
}

// MARK: - Подбираемое

final class Pickup: Thing {
    enum Kind {
        case spark(Int)
        case power(PowerKind)
        case heart
        case crew(Friend)
        case chest
    }

    let kind: Kind
    private let visual = SKNode()

    init(kind: Kind, tint: SKColor) {
        self.kind = kind
        let r: CGFloat
        switch kind {
        case .spark: r = 10
        case .power: r = 22
        case .heart: r = 20
        case .crew: r = 32
        case .chest: r = 26
        }
        super.init(radius: r)
        zPosition = Z.items
        addChild(visual)
        visual.setScale(Layout.scale)
        build(tint: tint)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func build(tint: SKColor) {
        switch kind {
        case .spark(let value):
            let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 34, height: 34))
            glow.color = value > 1 ? Palette.sun : tint
            glow.colorBlendFactor = 1
            glow.blendMode = Palette.glowBlend
            visual.addChild(glow)
            let star = SKShapeNode(path: Shapes.star(points: 4, outer: value > 1 ? 10 : 7, inner: value > 1 ? 4 : 3))
            star.fillColor = .white
            star.strokeColor = value > 1 ? Palette.sun : tint
            star.lineWidth = 1.5
            visual.addChild(star)
            star.run(.repeatForever(.rotate(byAngle: .pi, duration: 1.2)))
        case .power(let p):
            let ring = SKShapeNode(circleOfRadius: 22)
            ring.fillColor = p.color.withAlpha(0.3)
            ring.strokeColor = p.color
            ring.lineWidth = 3
            visual.addChild(ring)
            visual.addChild(SKLabelNode.emoji(p.emoji, size: 22))
            ring.run(.repeatForever(.sequence([.scale(to: 1.15, duration: 0.35), .scale(to: 1, duration: 0.35)])))
        case .heart:
            let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 60, height: 60))
            glow.color = Palette.berry
            glow.colorBlendFactor = 1
            glow.blendMode = Palette.glowBlend
            visual.addChild(glow)
            let h = SKLabelNode.emoji("❤️", size: 28)
            visual.addChild(h)
            h.run(.repeatForever(.sequence([.scale(to: 1.2, duration: 0.25), .scale(to: 1, duration: 0.25)])))
        case .crew(let f):
            let bubble = SKShapeNode(circleOfRadius: 32)
            bubble.fillColor = SKColor(hex: 0xBFE6FF, alpha: 0.25)
            bubble.strokeColor = SKColor(hex: 0xBFE6FF)
            bubble.lineWidth = 3
            visual.addChild(bubble)
            let bars = SKLabelNode.make("| | |", size: 30, color: SKColor(white: 1, alpha: 0.35), font: Fonts.title)
            visual.addChild(bars)
            let animal = SKLabelNode.emoji(f.emoji, size: 32)
            visual.addChild(animal)
            let help = SKLabelNode.make("SOS!", size: 12, color: Palette.berry, font: Fonts.title)
            help.position = CGPoint(x: 0, y: 44)
            visual.addChild(help)
            help.run(.repeatForever(.sequence([.fadeAlpha(to: 0.2, duration: 0.3), .fadeAlpha(to: 1, duration: 0.3)])))
            bubble.run(.repeatForever(.sequence([.scaleX(to: 1.06, y: 0.95, duration: 0.4), .scaleX(to: 0.95, y: 1.06, duration: 0.4)])))
        case .chest:
            let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 90, height: 90))
            glow.color = Palette.sun
            glow.colorBlendFactor = 1
            glow.blendMode = Palette.glowBlend
            visual.addChild(glow)
            let box = SKLabelNode.emoji("🎁", size: 40)
            visual.addChild(box)
            box.run(.repeatForever(.sequence([.rotate(toAngle: 0.2, duration: 0.2), .rotate(toAngle: -0.2, duration: 0.2)])))
        }
    }

    override func update(dt: TimeInterval, scroll: CGFloat, ctx: ThingContext) {
        let toLumi = ctx.lumiPosition - position
        let dist = toLumi.length
        var attract: CGFloat = 0
        switch kind {
        case .spark: attract = ctx.magnetRadius
        case .power, .heart, .chest: attract = 70 * Layout.scale
        case .crew: attract = 0
        }
        if dist < attract && dist > 1 {
            let dir = toLumi.normalized
            let f = min(1, CGFloat(dt) * 8)
            let pull = 900 * Layout.scale
            velocity.dx = velocity.dx.lerp(to: dir.x * pull, f)
            velocity.dy = velocity.dy.lerp(to: dir.y * pull + scroll / CGFloat(max(dt, 0.001)), f)
        } else if case .spark = kind {
            velocity.dx *= (1 - min(1, CGFloat(dt) * 3))
            velocity.dy = velocity.dy.lerp(to: 0, min(1, CGFloat(dt) * 3))
        }
        super.update(dt: dt, scroll: scroll, ctx: ctx)
    }
}

// MARK: - Босс

final class Boss: SKNode {
    let info: BossInfo
    let maxHP: CGFloat
    private(set) var hp: CGFloat
    let loop: Int
    private let content = SKNode()
    private let ring = SKShapeNode()
    private let bodyShape = SKShapeNode()
    private let face: SKLabelNode
    private var time: TimeInterval = 0
    private var patternIndex = 0
    private var patternTime: TimeInterval = 0
    private var shotTimer: TimeInterval = 1.2
    private var spiral: CGFloat = 0
    private var charge: (target: CGPoint, back: CGPoint, t: TimeInterval)?
    private(set) var hasArrived = false
    private(set) var isDefeated = false
    private var flashing = false
    var radius: CGFloat { 64 * Layout.scale }

    init(step: Int, difficulty: CGFloat) {
        info = Bosses.info(forStep: step)
        loop = Worlds.dreamNumber(forStep: step)
        let hpValue = (90 + CGFloat(step) * 35) * difficulty
        maxHP = hpValue
        hp = hpValue
        face = SKLabelNode.emoji(info.emoji, size: 80)
        super.init()
        zPosition = Z.hazards + 5
        addChild(content)
        content.setScale(Layout.scale)

        let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 300, height: 300))
        glow.color = info.color
        glow.colorBlendFactor = 1
        glow.blendMode = Palette.glowBlend
        glow.alpha = 0.7
        content.addChild(glow)

        ring.path = Shapes.star(points: 14, outer: 88, inner: 74)
        ring.strokeColor = info.color
        ring.lineWidth = 4
        ring.fillColor = .clear
        content.addChild(ring)

        bodyShape.path = CGPath(ellipseIn: CGRect(x: -64, y: -64, width: 128, height: 128), transform: nil)
        bodyShape.fillColor = info.color.mixed(with: SKColor(hex: 0x2B1E3F), 0.55)
        bodyShape.strokeColor = info.color
        bodyShape.lineWidth = 5
        content.addChild(bodyShape)

        content.addChild(face)
        face.run(.repeatForever(.sequence([.scale(to: 1.08, duration: 0.5), .scale(to: 0.95, duration: 0.5)])))

        if loop > 1 {
            let tag = SKLabelNode.make("v\(loop).0", size: 18, color: Palette.berry, font: Fonts.title)
            tag.position = CGPoint(x: 60, y: 60)
            content.addChild(tag)
        }
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    var enraged: Bool { hp < maxHP * 0.4 }

    struct Output {
        var shots: [Shot] = []
        var summons: [CGPoint] = []
    }

    func update(dt: TimeInterval, lumi: CGPoint, bounds: CGRect) -> Output {
        var out = Output()
        guard !isDefeated else { return out }
        time += dt
        let s = Layout.scale
        let t = CGFloat(time)
        let restY = bounds.maxY - 190 * s
        ring.zRotation += CGFloat(dt) * (enraged ? 2.5 : 1)

        if !hasArrived {
            position.y -= 160 * s * CGFloat(dt)
            if position.y <= restY {
                position.y = restY
                hasArrived = true
                time = 0
            }
            return out
        }

        let patterns = info.patterns
        let pattern = patterns[patternIndex % patterns.count]

        // Рывок-таран (паттерн 5)
        if var c = charge {
            c.t += dt
            if c.t < 0.45 {
                position = position.lerp(to: c.target, 0.12)
            } else if c.t < 1.2 {
                position = position.lerp(to: c.back, 0.08)
            } else {
                charge = nil
                return out
            }
            charge = c
            return out
        }

        position.x = bounds.midX + sin(t * (enraged ? 1.0 : 0.7)) * bounds.width * 0.28
        position.y = restY + sin(t * 1.4) * 14 * s

        patternTime += dt
        shotTimer -= dt
        if patternTime > 5 {
            patternTime = 0
            patternIndex += 1
            shotTimer = 0.8
            return out
        }
        guard shotTimer <= 0 else { return out }

        let rate: Double = (enraged ? 0.7 : 1) / Double(1 + CGFloat(loop - 1) * 0.15)
        let speedMul: CGFloat = (enraged ? 1.2 : 1) * (1 + CGFloat(loop - 1) * 0.1) * s
        switch pattern {
        case 0: // кольцо
            shotTimer = 1.1 * rate
            let n = 14 + min(loop * 3, 12)
            for i in 0..<n {
                let a = t + CGFloat(i) / CGFloat(n) * 2 * .pi
                out.shots.append(Shot(origin: position, velocity: CGVector(angle: a, speed: 160 * speedMul), big: false))
            }
        case 1: // прицельный веер
            shotTimer = 0.6 * rate
            let base = atan2(lumi.y - position.y, lumi.x - position.x)
            let arms = enraged ? 3 : 2
            for i in -arms...arms {
                out.shots.append(Shot(origin: position, velocity: CGVector(angle: base + CGFloat(i) * 0.17, speed: 270 * speedMul), big: false))
            }
        case 2: // спираль
            shotTimer = 0.08 * rate
            spiral += 0.35
            let arms = enraged ? 3 : 2
            for k in 0..<arms {
                let a = spiral + CGFloat(k) * 2 * .pi / CGFloat(arms)
                out.shots.append(Shot(origin: position, velocity: CGVector(angle: a, speed: 200 * speedMul), big: false))
            }
        case 3: // вызов миньонов
            shotTimer = 2.2 * rate
            out.summons.append(position + CGPoint(x: -70 * s, y: -30 * s))
            out.summons.append(position + CGPoint(x: 70 * s, y: -30 * s))
        case 4: // дождь сверху
            shotTimer = 0.22 * rate
            let x = CGFloat.rand(bounds.minX + 20 * s, bounds.maxX - 20 * s)
            out.shots.append(Shot(origin: CGPoint(x: x, y: bounds.maxY + 10), velocity: CGVector(dx: 0, dy: -240 * speedMul), big: Bool.random()))
        default: // таран
            shotTimer = 2.4 * rate
            let back = position
            charge = (target: CGPoint(x: lumi.x, y: max(lumi.y, bounds.minY + 120 * s)), back: back, t: 0)
            bodyShape.run(.sequence([.scale(to: 1.15, duration: 0.1), .scale(to: 1, duration: 0.1)]))
        }
        return out
    }

    var isCharging: Bool { charge != nil }

    /// true — босс повержен.
    func applyDamage(_ amount: CGFloat) -> Bool {
        guard hasArrived, !isDefeated else { return false }
        hp -= amount
        if !flashing {
            flashing = true
            bodyShape.fillColor = .white
            run(.sequence([.wait(forDuration: 0.05), .run { [weak self] in
                guard let self = self else { return }
                self.bodyShape.fillColor = self.info.color.mixed(with: SKColor(hex: 0x2B1E3F), 0.55)
                self.flashing = false
            }]))
        }
        if hp <= 0 {
            isDefeated = true
            return true
        }
        return false
    }

    func explode(completion: @escaping () -> Void) {
        let shake = SKAction.sequence([.moveBy(x: 8, y: 0, duration: 0.04), .moveBy(x: -16, y: 0, duration: 0.08), .moveBy(x: 8, y: 0, duration: 0.04)])
        run(.sequence([
            .repeat(shake, count: 8),
            .group([.scale(to: 2, duration: 0.3), .fadeOut(withDuration: 0.3)]),
            .run(completion),
            .removeFromParent()
        ]))
    }
}
