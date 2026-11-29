//
//  Director.swift
//  «Сказочник»: решает, что прилетит навстречу Люми, когда случится сюрприз
//  и когда появится Серая Дрёма. Мир за миром — бесконечно.
//

import SpriteKit

// MARK: - Эффекты

enum FX {
    static func burst(at p: CGPoint, color: SKColor, count: Int = 18, power: CGFloat = 1) -> SKEmitterNode {
        let e = SKEmitterNode()
        e.particleTexture = TextureFactory.glow
        e.particleBirthRate = 4000
        e.numParticlesToEmit = count
        e.particleLifetime = 0.6
        e.particleLifetimeRange = 0.25
        e.emissionAngleRange = .pi * 2
        e.particleSpeed = 160 * power * Layout.scale
        e.particleSpeedRange = 90 * power * Layout.scale
        e.particleAlphaSpeed = -1.6
        e.particleScale = 0.3 * Layout.scale
        e.particleScaleRange = 0.15
        e.particleScaleSpeed = -0.3
        e.particleColor = color
        e.particleColorBlendFactor = 1
        e.particleBlendMode = Palette.glowBlend
        e.position = p
        e.zPosition = Z.effects
        e.run(.sequence([.wait(forDuration: 1.2), .removeFromParent()]))
        return e
    }

    static func confetti(at p: CGPoint, count: Int = 60) -> SKEmitterNode {
        let e = SKEmitterNode()
        e.particleTexture = TextureFactory.square
        e.particleBirthRate = 3000
        e.numParticlesToEmit = count
        e.particleLifetime = 1.6
        e.emissionAngle = .pi / 2
        e.emissionAngleRange = .pi
        e.particleSpeed = 320 * Layout.scale
        e.particleSpeedRange = 160 * Layout.scale
        e.yAcceleration = -500 * Layout.scale
        e.particleRotationRange = .pi * 2
        e.particleRotationSpeed = 6
        e.particleScale = 0.9 * Layout.scale
        e.particleScaleRange = 0.4
        e.particleColor = SKColor(hex: 0xFF8FC7)
        e.particleColorRedRange = 1
        e.particleColorGreenRange = 1
        e.particleColorBlueRange = 1
        e.particleColorBlendFactor = 1
        e.particleAlphaSpeed = -0.5
        e.position = p
        e.zPosition = Z.effects + 2
        e.run(.sequence([.wait(forDuration: 2.2), .removeFromParent()]))
        return e
    }

    static func hearts(at p: CGPoint) -> SKEmitterNode {
        let e = SKEmitterNode()
        e.particleTexture = TextureFactory.heart
        e.particleBirthRate = 2000
        e.numParticlesToEmit = 12
        e.particleLifetime = 1.0
        e.emissionAngle = .pi / 2
        e.emissionAngleRange = 1.4
        e.particleSpeed = 130 * Layout.scale
        e.particleSpeedRange = 60 * Layout.scale
        e.particleScale = 0.6 * Layout.scale
        e.particleScaleRange = 0.3
        e.particleColor = SKColor(hex: 0xFF6FA5)
        e.particleColorBlendFactor = 1
        e.particleAlphaSpeed = -1
        e.position = p
        e.zPosition = Z.effects + 1
        e.run(.sequence([.wait(forDuration: 1.4), .removeFromParent()]))
        return e
    }

    static func ring(at p: CGPoint, color: SKColor, radius: CGFloat, duration: TimeInterval = 0.45) -> SKShapeNode {
        let ring = SKShapeNode(circleOfRadius: 10)
        ring.strokeColor = color
        ring.lineWidth = 4
        ring.fillColor = .clear
        ring.position = p
        ring.zPosition = Z.effects
        ring.run(.sequence([
            .group([.scale(to: radius / 10, duration: duration), .fadeOut(withDuration: duration)]),
            .removeFromParent()
        ]))
        return ring
    }

    static func flash(size: CGSize, color: SKColor, alpha: CGFloat = 0.4) -> SKSpriteNode {
        let f = SKSpriteNode(color: color, size: size)
        f.position = CGPoint(x: size.width / 2, y: size.height / 2)
        f.zPosition = Z.overlay - 1
        f.alpha = alpha
        f.run(.sequence([.fadeOut(withDuration: 0.4), .removeFromParent()]))
        return f
    }
}

// MARK: - Сказочник

final class Director {
    enum Phase { case flying, drema }

    struct Output {
        var pickups: [Pickup] = []
        var hazards: [Hazard] = []
        var event: EventKind?
        var startDrema = false
    }

    private(set) var step: Int
    private(set) var phase: Phase = .flying
    private(set) var worldMeters: CGFloat = 0
    private var patternCooldown: CGFloat = 40
    private var friendCooldown: CGFloat = 160
    private var powerCooldown: CGFloat = 120
    private var eventTimer: TimeInterval = 12
    private var lastEvent: EventKind?
    private var keyTimer: TimeInterval = 2
    private(set) var keysSpawned = 0
    let perk: Perk?

    init(startStep: Int, perk: Perk?) {
        self.step = startStep
        self.perk = perk
    }

    var world: World { Worlds.world(forStep: step) }
    var dream: Int { Worlds.dreamNumber(forStep: step) }
    var worldLength: CGFloat { Worlds.length(forStep: step) }
    var progress: CGFloat { phase == .drema ? 1 : (worldMeters / worldLength).clamped(0, 1) }

    /// Скорость растёт медленно и мягко — игра остаётся спокойной.
    var speedMultiplier: CGFloat {
        1 + min(CGFloat(step) * 0.05, 0.55) + progress * 0.08
    }

    /// Насколько часто встречаются тучки (0…1).
    private var hazardDensity: CGFloat {
        (0.35 + CGFloat(step) * 0.06 + progress * 0.1).clamped(0.35, 0.8)
    }

    // MARK: Обновление

    func update(dt: TimeInterval, meters: CGFloat, bounds: CGRect, eventsAllowed: Bool) -> Output {
        var out = Output()
        guard phase == .flying else { return out }

        worldMeters += meters
        if worldMeters >= worldLength {
            phase = .drema
            keysSpawned = 0
            keyTimer = 2.5
            out.startDrema = true
            return out
        }

        patternCooldown -= meters
        if patternCooldown <= 0 {
            patternCooldown = CGFloat.rand(26, 40) / speedMultiplier.squareRoot()
            makePattern(bounds: bounds, into: &out)
        }

        friendCooldown -= meters
        if friendCooldown <= 0 {
            friendCooldown = perk == .friendFinder ? CGFloat.rand(170, 230) : CGFloat.rand(260, 340)
            out.pickups.append(makeFriendBubble(bounds: bounds))
        }

        powerCooldown -= meters
        if powerCooldown <= 0 {
            powerCooldown = perk == .morePowers ? CGFloat.rand(100, 140) : CGFloat.rand(170, 240)
            let p = Pickup(kind: .power(PowerKind.allCases.randomElement() ?? .magnet), tint: world.accent)
            p.position = CGPoint(x: randomX(bounds, margin: 60), y: bounds.maxY + 60 * Layout.scale)
            out.pickups.append(p)
        }

        if eventsAllowed {
            eventTimer -= dt
            if eventTimer <= 0 {
                eventTimer = Double.rand(16, 24)
                var choices = EventKind.allCases.filter { $0 != lastEvent }
                if step == 0 { choices.removeAll { $0 == .sleepyRain || $0 == .nightfall } }
                if let e = choices.randomElement() {
                    lastEvent = e
                    out.event = e
                }
            }
        }
        return out
    }

    /// Во время встречи с Дрёмой — по одному ключику.
    func updateDrema(dt: TimeInterval, bounds: CGRect, keysCollected: Int) -> Pickup? {
        guard phase == .drema else { return nil }
        guard keysSpawned <= keysCollected, keysCollected < 3 else { return nil }
        keyTimer -= dt
        guard keyTimer <= 0 else { return nil }
        keyTimer = perk == .starKeys ? 1.2 : 2.2
        keysSpawned += 1
        let key = Pickup(kind: .key, tint: Palette.sun)
        key.position = CGPoint(x: randomX(bounds, margin: 70), y: bounds.maxY + 40 * Layout.scale)
        return key
    }

    /// Ключик улетел за экран — можно выпустить новый.
    func keyMissed() {
        keysSpawned = max(0, keysSpawned - 1)
        keyTimer = 0.8
    }

    func dremaBefriended() {
        step += 1
        phase = .flying
        worldMeters = 0
        patternCooldown = 60
        eventTimer = Double.rand(10, 16)
    }

    // MARK: Узоры

    private func randomX(_ b: CGRect, margin: CGFloat = 50) -> CGFloat {
        CGFloat.rand(b.minX + margin * Layout.scale, b.maxX - margin * Layout.scale)
    }

    private func orb(_ x: CGFloat, _ y: CGFloat, value: Int = 1) -> Pickup {
        let o = Pickup(kind: .orb(value), tint: world.accent)
        o.position = CGPoint(x: x, y: y)
        return o
    }

    private func hazard(_ kind: Hazard.Kind, _ x: CGFloat, _ y: CGFloat) -> Hazard {
        let h = Hazard(kind: kind, tint: world.accent)
        h.position = CGPoint(x: x, y: y)
        h.setOrigin(x)
        return h
    }

    private func makePattern(bounds b: CGRect, into out: inout Output) {
        let s = Layout.scale
        let top = b.maxY + 50 * s
        let withHazard = CGFloat.random(in: 0...1) < hazardDensity

        if !withHazard {
            switch Int.random(in: 0..<5) {
            case 0: // вертикальная линия
                let x = randomX(b, margin: 40)
                for i in 0..<6 { out.pickups.append(orb(x, top + CGFloat(i) * 34 * s)) }
            case 1: // волна
                let cx = b.midX
                let amp = min(b.width * 0.3, 160 * s)
                for i in 0..<10 {
                    let x = cx + sin(CGFloat(i) * 0.6) * amp
                    out.pickups.append(orb(x, top + CGFloat(i) * 30 * s))
                }
            case 2: // кольцо
                let c = CGPoint(x: randomX(b, margin: 90), y: top + 70 * s)
                for i in 0..<8 {
                    let a = CGFloat(i) / 8 * 2 * .pi
                    out.pickups.append(orb(c.x + cos(a) * 55 * s, c.y + sin(a) * 55 * s))
                }
                out.pickups.append(orb(c.x, c.y, value: 3))
            case 3: // сердечко из огоньков
                let c = CGPoint(x: randomX(b, margin: 90), y: top + 60 * s)
                for i in 0..<14 {
                    let t = CGFloat(i) / 14 * 2 * .pi
                    let hx = 16 * pow(sin(t), 3)
                    let hy = 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)
                    out.pickups.append(orb(c.x + hx * 4 * s, c.y + hy * 4 * s))
                }
            default: // диагональ
                let fromLeft = Bool.random()
                for i in 0..<7 {
                    let t = CGFloat(i) / 6
                    let x = fromLeft ? b.minX + 50 * s + t * (b.width - 100 * s) : b.maxX - 50 * s - t * (b.width - 100 * s)
                    out.pickups.append(orb(x, top + CGFloat(i) * 32 * s))
                }
            }
            return
        }

        var options = [0, 1, 2]
        if step >= 1 || progress > 0.4 { options += [3, 4] }
        if step >= 2 { options += [5, 6] }

        switch options.randomElement() ?? 0 {
        case 0: // одна тучка и огоньки вокруг
            let x = randomX(b, margin: 60)
            out.hazards.append(hazard(.cloud, x, top + 40 * s))
            let side: CGFloat = x > b.midX ? -1 : 1
            for i in 0..<4 { out.pickups.append(orb(x + side * 80 * s, top + CGFloat(i) * 30 * s)) }
        case 1: // две тучки и коридор
            let gap = CGFloat.rand(b.minX + 110 * s, b.maxX - 110 * s)
            out.hazards.append(hazard(.cloud, gap - 105 * s, top + 30 * s))
            out.hazards.append(hazard(.cloud, gap + 105 * s, top + 30 * s))
            for i in 0..<4 { out.pickups.append(orb(gap, top + CGFloat(i) * 28 * s)) }
        case 2: // плавающая тучка
            out.hazards.append(hazard(.drifter, b.midX + CGFloat.rand(-60, 60) * s, top + 30 * s))
            for i in 0..<3 { out.pickups.append(orb(randomX(b), top + 120 * s + CGFloat(i) * 30 * s)) }
        case 3: // большая тучка
            let x = randomX(b, margin: 90)
            out.hazards.append(hazard(.bigCloud, x, top + 50 * s))
            out.pickups.append(orb(x, top + 140 * s, value: 3))
        case 4: // вертушка с огоньками рядом
            let x = randomX(b, margin: 100)
            out.hazards.append(hazard(.spinner, x, top + 70 * s))
            out.pickups.append(orb(x, top + 160 * s, value: 3))
        case 5: // стенка с дырочкой
            let count = max(3, Int(b.width / (110 * s)))
            let hole = Int.random(in: 0..<count)
            let stepX = b.width / CGFloat(count)
            for i in 0..<count where i != hole {
                out.hazards.append(hazard(.cloud, b.minX + stepX * (CGFloat(i) + 0.5), top + 30 * s))
            }
            let hx = b.minX + stepX * (CGFloat(hole) + 0.5)
            for i in 0..<5 { out.pickups.append(orb(hx, top - 40 * s + CGFloat(i) * 26 * s)) }
        default: // два «плавунчика»
            out.hazards.append(hazard(.drifter, b.minX + b.width * 0.3, top + 20 * s))
            out.hazards.append(hazard(.drifter, b.minX + b.width * 0.7, top + 170 * s))
        }
    }

    private func makeFriendBubble(bounds b: CGRect) -> Pickup {
        let rescued = Save.shared.rescuedFriends
        let local = Friends.friends(inWorld: world.index)
        let fresh = local.filter { !rescued.contains($0.id) }
        let anyFresh = Friends.all.filter { !rescued.contains($0.id) }
        var friend: Friend = local.randomElement() ?? Friends.all[0]
        if let f = fresh.randomElement() {
            friend = f
        } else if Double.chance(0.3), let f = anyFresh.randomElement() {
            friend = f
        }
        let p = Pickup(kind: .friend(friend), tint: world.accent)
        p.position = CGPoint(x: randomX(b, margin: 70), y: b.maxY + 60 * Layout.scale)
        return p
    }
}
