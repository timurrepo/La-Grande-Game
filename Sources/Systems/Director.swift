//
//  Director.swift
//  Режиссёр боя: волны Зевунов, искры, бонусы, союзники, неожиданные события и боссы.
//  Сложность растёт и внутри мира, и от круга к кругу — бесконечно.
//

import SpriteKit

// MARK: - Эффекты

enum FX {
    static func burst(at p: CGPoint, color: SKColor, count: Int = 18, power: CGFloat = 1) -> SKEmitterNode {
        let e = SKEmitterNode()
        e.particleTexture = TextureFactory.glow
        e.particleBirthRate = 4000
        e.numParticlesToEmit = count
        e.particleLifetime = 0.55
        e.particleLifetimeRange = 0.25
        e.emissionAngleRange = .pi * 2
        e.particleSpeed = 200 * power * Layout.scale
        e.particleSpeedRange = 120 * power * Layout.scale
        e.particleAlphaSpeed = -1.7
        e.particleScale = 0.32 * Layout.scale * power
        e.particleScaleRange = 0.15
        e.particleScaleSpeed = -0.35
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
        e.particleSpeed = 340 * Layout.scale
        e.particleSpeedRange = 160 * Layout.scale
        e.yAcceleration = -520 * Layout.scale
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
        e.particleSpeed = 140 * Layout.scale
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
        ring.lineWidth = 5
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
        f.run(.sequence([.fadeOut(withDuration: 0.35), .removeFromParent()]))
        return f
    }
}

// MARK: - Режиссёр

final class Director {
    enum Phase { case fighting, boss }

    struct Output {
        var enemies: [Enemy] = []
        var pickups: [Pickup] = []
        var event: EventKind?
        var startBoss = false
    }

    private(set) var step: Int
    private(set) var phase: Phase = .fighting
    private(set) var worldMeters: CGFloat = 0
    private var waveCooldown: TimeInterval = 1.5
    private var crewCooldown: CGFloat = 280
    private var powerCooldown: CGFloat = 200
    private var eventTimer: TimeInterval = 18
    private var lastEvent: EventKind?
    private var escortTimer: TimeInterval = 5
    let perk: Perk?

    init(startStep: Int, perk: Perk?) {
        self.step = startStep
        self.perk = perk
    }

    var world: World { Worlds.world(forStep: step) }
    var loop: Int { Worlds.dreamNumber(forStep: step) }
    var worldLength: CGFloat { Worlds.length(forStep: step) }
    var progress: CGFloat { phase == .boss ? 1 : (worldMeters / worldLength).clamped(0, 1) }

    /// Множитель силы врагов.
    var difficulty: CGFloat {
        1 + CGFloat(step) * 0.28 + progress * 0.3
    }

    var speedMultiplier: CGFloat {
        1 + min(CGFloat(step) * 0.06, 0.7) + progress * 0.1
    }

    func update(dt: TimeInterval, meters: CGFloat, bounds: CGRect, eventsAllowed: Bool) -> Output {
        var out = Output()

        if phase == .boss {
            escortTimer -= dt
            if escortTimer <= 0 {
                escortTimer = max(3.5, 7 - Double(step) * 0.3)
                out.enemies.append(make(.zevun, x: randomX(bounds), bounds: bounds))
                if Double.chance(0.3) {
                    let p = Pickup(kind: .power(PowerKind.allCases.randomElement() ?? .triple), tint: world.accent)
                    p.position = CGPoint(x: randomX(bounds), y: bounds.maxY + 40 * Layout.scale)
                    out.pickups.append(p)
                }
            }
            return out
        }

        worldMeters += meters
        if worldMeters >= worldLength {
            phase = .boss
            escortTimer = 6
            out.startBoss = true
            return out
        }

        waveCooldown -= dt
        if waveCooldown <= 0 {
            let base = max(0.6, 1.7 - Double(step) * 0.1 - Double(progress) * 0.3)
            waveCooldown = base * Double.rand(0.75, 1.25)
            out.enemies += makeWave(bounds: bounds)
            if Double.chance(0.55) { out.pickups += makeSparkLine(bounds: bounds) }
        }

        crewCooldown -= meters
        if crewCooldown <= 0 {
            crewCooldown = CGFloat.rand(320, 420)
            out.pickups.append(makeCrewBubble(bounds: bounds))
        }

        powerCooldown -= meters
        if powerCooldown <= 0 {
            powerCooldown = CGFloat.rand(170, 240)
            let p = Pickup(kind: .power(PowerKind.allCases.randomElement() ?? .triple), tint: world.accent)
            p.position = CGPoint(x: randomX(bounds, margin: 60), y: bounds.maxY + 50 * Layout.scale)
            out.pickups.append(p)
        }

        if eventsAllowed {
            eventTimer -= dt
            if eventTimer <= 0 {
                eventTimer = Double.rand(15, 22)
                var choices = EventKind.allCases.filter { $0 != lastEvent }
                if step == 0 && progress < 0.3 { choices.removeAll { $0 == .laserGrid || $0 == .meteorShower } }
                if let e = choices.randomElement() {
                    lastEvent = e
                    out.event = e
                }
            }
        }
        return out
    }

    func bossDefeated() {
        step += 1
        phase = .fighting
        worldMeters = 0
        waveCooldown = 3
        eventTimer = Double.rand(12, 18)
    }

    // MARK: - Помощники

    func randomX(_ b: CGRect, margin: CGFloat = 40) -> CGFloat {
        CGFloat.rand(b.minX + margin * Layout.scale, b.maxX - margin * Layout.scale)
    }

    func make(_ kind: EnemyKind, x: CGFloat, yOffset: CGFloat = 0, bounds: CGRect) -> Enemy {
        let e = Enemy(kind: kind, difficulty: difficulty)
        e.position = CGPoint(x: x, y: bounds.maxY + 40 * Layout.scale + yOffset * Layout.scale)
        e.originX = x
        return e
    }

    private func spark(_ x: CGFloat, _ y: CGFloat, value: Int = 1) -> Pickup {
        let p = Pickup(kind: .spark(value), tint: world.accent)
        p.position = CGPoint(x: x, y: y)
        return p
    }

    // MARK: - Волны

    private enum Wave {
        case single, line, vee, snake, shooters, rammers, tank, swarm, mixed
    }

    private func pickWave() -> Wave {
        var w: [(Wave, Int)] = [(.single, 4), (.line, 3), (.vee, 3), (.snake, 3)]
        if step >= 1 || progress > 0.25 { w += [(.shooters, 3), (.rammers, 3)] }
        if step >= 1 || progress > 0.5 { w += [(.tank, 2)] }
        if step >= 2 { w += [(.swarm, 2), (.mixed, 3)] }
        let total = w.reduce(0) { $0 + $1.1 }
        var r = Int.random(in: 0..<total)
        for (wave, weight) in w {
            if r < weight { return wave }
            r -= weight
        }
        return .single
    }

    private func makeWave(bounds b: CGRect) -> [Enemy] {
        let s = Layout.scale
        switch pickWave() {
        case .single:
            var kinds: [EnemyKind] = [.zevun, .zevun, .shatun]
            if step >= 1 { kinds += [.plevun, .taran] }
            return [make(kinds.randomElement() ?? .zevun, x: randomX(b), bounds: b)]
        case .line:
            let n = max(3, min(7, Int((b.width - 60 * s) / (60 * s))))
            let stepX = (b.width - 80 * s) / CGFloat(n - 1)
            return (0..<n).map { i -> Enemy in
                make(.zevun, x: b.minX + 40 * s + stepX * CGFloat(i), yOffset: CGFloat(i % 2) * 24, bounds: b)
            }
        case .vee:
            let cx = randomX(b, margin: 120)
            let offsets: [(CGFloat, CGFloat)] = [(0, 0), (-50, 45), (50, 45), (-100, 90), (100, 90)]
            return offsets.map { o -> Enemy in make(.zevun, x: cx + o.0 * s, yOffset: o.1, bounds: b) }
        case .snake:
            let x = randomX(b, margin: 110)
            return (0..<6).map { i -> Enemy in
                let e = make(.shatun, x: x, yOffset: CGFloat(i) * 45, bounds: b)
                e.phase = -CGFloat(i) * 0.85
                return e
            }
        case .shooters:
            return [make(.plevun, x: b.minX + b.width * 0.28, bounds: b),
                    make(.plevun, x: b.minX + b.width * 0.72, yOffset: 30, bounds: b)]
        case .rammers:
            return (0..<3).map { i -> Enemy in make(.taran, x: randomX(b), yOffset: CGFloat(i) * 70, bounds: b) }
        case .tank:
            let x = randomX(b, margin: 90)
            return [make(.bronya, x: x, bounds: b),
                    make(.zevun, x: x - 60 * s, yOffset: 40, bounds: b),
                    make(.zevun, x: x + 60 * s, yOffset: 40, bounds: b)]
        case .swarm:
            return (0..<10).map { i -> Enemy in make(.mini, x: randomX(b, margin: 25), yOffset: CGFloat(i) * 22, bounds: b) }
        case .mixed:
            return [make(.plevun, x: b.midX, bounds: b),
                    make(.taran, x: b.minX + b.width * 0.2, yOffset: 60, bounds: b),
                    make(.taran, x: b.minX + b.width * 0.8, yOffset: 60, bounds: b),
                    make(.shatun, x: randomX(b), yOffset: 120, bounds: b)]
        }
    }

    private func makeSparkLine(bounds b: CGRect) -> [Pickup] {
        let s = Layout.scale
        let top = b.maxY + 60 * s
        switch Int.random(in: 0..<3) {
        case 0:
            let x = randomX(b)
            return (0..<6).map { i -> Pickup in spark(x, top + CGFloat(i) * 32 * s) }
        case 1:
            let amp = min(b.width * 0.3, 160 * s)
            return (0..<9).map { i -> Pickup in spark(b.midX + sin(CGFloat(i) * 0.7) * amp, top + CGFloat(i) * 28 * s) }
        default:
            let c = CGPoint(x: randomX(b, margin: 90), y: top + 70 * s)
            var list = (0..<8).map { i -> Pickup in
                let a = CGFloat(i) / 8 * 2 * .pi
                return spark(c.x + cos(a) * 50 * s, c.y + sin(a) * 50 * s)
            }
            list.append(spark(c.x, c.y, value: 5))
            return list
        }
    }

    private func makeCrewBubble(bounds b: CGRect) -> Pickup {
        let rescued = Save.shared.rescuedFriends
        let local = Friends.friends(inWorld: world.index)
        var friend: Friend = local.randomElement() ?? Friends.all[0]
        if let f = local.first(where: { !rescued.contains($0.id) }) {
            friend = f
        } else if Double.chance(0.35), let f = Friends.all.first(where: { !rescued.contains($0.id) }) {
            friend = f
        }
        let p = Pickup(kind: .crew(friend), tint: world.accent)
        p.position = CGPoint(x: randomX(b, margin: 70), y: b.maxY + 60 * Layout.scale)
        return p
    }
}
