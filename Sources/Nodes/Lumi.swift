//
//  Lumi.swift
//  Светлячок Люми: крылышки машут, глазки моргают, щёчки краснеют. Можно наряжать.
//

import SpriteKit

final class Lumi: SKNode {
    enum Mood { case happy, wow, ouch, sleepy }

    private let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 110, height: 110))
    private let leftWing = SKShapeNode(ellipseOf: CGSize(width: 20, height: 30))
    private let rightWing = SKShapeNode(ellipseOf: CGSize(width: 20, height: 30))
    private let tail = SKShapeNode(circleOfRadius: 10)
    private let tailGlow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 46, height: 46))
    private let body = SKShapeNode(circleOfRadius: 15)
    private let eyes = SKNode()
    private let mouth = SKShapeNode()
    private let antennae = SKNode()
    private let shieldBubble = SKShapeNode(circleOfRadius: 34)
    private let content = SKNode()
    private var hatLabel: SKLabelNode?
    private var trail: SKEmitterNode?

    private(set) var mainColor: SKColor = SKColor(hex: 0xFFD54A)
    private var isRainbow = false
    private var hue: CGFloat = 0
    private var mood: Mood = .happy
    private var bobTime: TimeInterval = 0

    /// Радиус для столкновений (с учётом масштаба экрана).
    var radius: CGFloat { 15 * Layout.scale }

    override init() {
        super.init()
        zPosition = Z.lumi
        addChild(content)
        buildBody()
        setScale(Layout.scale)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Сборка

    private func buildBody() {
        glow.blendMode = Palette.glowBlend
        glow.colorBlendFactor = 1
        glow.alpha = Theme.isDark ? 0.55 : 0.35
        content.addChild(glow)

        for (wing, side) in [(leftWing, -1.0), (rightWing, 1.0)] as [(SKShapeNode, CGFloat)] {
            wing.fillColor = SKColor(white: 1, alpha: 0.7)
            wing.strokeColor = SKColor(hex: 0xBFE6FF)
            wing.lineWidth = 1.5
            wing.position = CGPoint(x: side * 14, y: 10)
            wing.zRotation = side * -0.5
            content.addChild(wing)
            let flap = SKAction.sequence([
                .scaleX(to: 0.45, duration: 0.09),
                .scaleX(to: 1, duration: 0.09)
            ])
            wing.run(.repeatForever(flap))
        }

        tailGlow.blendMode = Palette.glowBlend
        tailGlow.colorBlendFactor = 1
        tailGlow.position = CGPoint(x: 0, y: -15)
        content.addChild(tailGlow)

        tail.position = CGPoint(x: 0, y: -15)
        tail.lineWidth = 0
        content.addChild(tail)

        body.lineWidth = 2
        content.addChild(body)

        for side in [-1.0, 1.0] as [CGFloat] {
            let stalk = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: CGPoint(x: side * 5, y: 12))
            path.addQuadCurve(to: CGPoint(x: side * 11, y: 26), control: CGPoint(x: side * 4, y: 22))
            stalk.path = path
            stalk.strokeColor = SKColor(hex: 0x5A3E2B)
            stalk.lineWidth = 2
            stalk.lineCap = .round
            antennae.addChild(stalk)
            let tip = SKShapeNode(circleOfRadius: 3)
            tip.position = CGPoint(x: side * 11, y: 26)
            tip.fillColor = SKColor(hex: 0xFF8FC7)
            tip.lineWidth = 0
            antennae.addChild(tip)
        }
        content.addChild(antennae)

        for side in [-1.0, 1.0] as [CGFloat] {
            let white = SKShapeNode(ellipseOf: CGSize(width: 9, height: 11))
            white.fillColor = .white
            white.strokeColor = SKColor(hex: 0x5A3E2B)
            white.lineWidth = 1
            white.position = CGPoint(x: side * 5.5, y: 3)
            let pupil = SKShapeNode(circleOfRadius: 3)
            pupil.fillColor = SKColor(hex: 0x2B1E3F)
            pupil.lineWidth = 0
            pupil.position = CGPoint(x: 0.5, y: -0.5)
            let shine = SKShapeNode(circleOfRadius: 1.2)
            shine.fillColor = .white
            shine.lineWidth = 0
            shine.position = CGPoint(x: 1.5, y: 1.5)
            pupil.addChild(shine)
            white.addChild(pupil)
            eyes.addChild(white)

            let cheek = SKShapeNode(ellipseOf: CGSize(width: 6, height: 3.5))
            cheek.fillColor = SKColor(hex: 0xFF8FB0, alpha: 0.75)
            cheek.lineWidth = 0
            cheek.position = CGPoint(x: side * 10, y: -3)
            content.addChild(cheek)
        }
        content.addChild(eyes)
        scheduleBlink()

        mouth.strokeColor = SKColor(hex: 0x5A3E2B)
        mouth.lineWidth = 1.6
        mouth.lineCap = .round
        mouth.position = CGPoint(x: 0, y: -6)
        content.addChild(mouth)
        setMood(.happy)

        shieldBubble.fillColor = SKColor(hex: 0x9FDBFF, alpha: 0.18)
        shieldBubble.strokeColor = SKColor(hex: 0x9FDBFF, alpha: 0.9)
        shieldBubble.lineWidth = 2.5
        shieldBubble.isHidden = true
        content.addChild(shieldBubble)

        applyColor(mainColor)
    }

    private func scheduleBlink() {
        let blink = SKAction.sequence([
            .wait(forDuration: 2.5, withRange: 2.5),
            .scaleY(to: 0.1, duration: 0.06),
            .scaleY(to: 1, duration: 0.08)
        ])
        eyes.run(.repeatForever(blink), withKey: "blink")
    }

    private func applyColor(_ color: SKColor) {
        body.fillColor = color
        body.strokeColor = color.mixed(with: SKColor(hex: 0x5A3E2B), 0.35)
        tail.fillColor = color.mixed(with: .white, 0.45)
        glow.color = color
        tailGlow.color = color
    }

    // MARK: - Наряды

    func applyLook(colorID: String, hatID: String, trailID: String, trailTarget: SKNode?) {
        let colorItem = Cosmetics.find(colorID)
        isRainbow = colorItem != nil && colorItem?.color == nil
        mainColor = colorItem?.color ?? SKColor(hex: 0xFFD54A)
        applyColor(mainColor)

        hatLabel?.removeFromParent()
        hatLabel = nil
        if let hat = Cosmetics.find(hatID), let emoji = hat.emoji {
            let label = SKLabelNode.emoji(emoji, size: 22)
            label.position = CGPoint(x: 0, y: 20)
            label.zPosition = 2
            content.addChild(label)
            hatLabel = label
        }

        trail?.removeFromParent()
        trail = nil
        if let item = Cosmetics.find(trailID), let style = item.trail {
            let emitter = Lumi.makeTrail(style: style, color: mainColor)
            emitter.position = CGPoint(x: 0, y: -16)
            emitter.targetNode = trailTarget
            emitter.zPosition = -1
            content.addChild(emitter)
            trail = emitter
        }
    }

    func applyCurrentLook(trailTarget: SKNode?) {
        let s = Save.shared
        applyLook(colorID: s.equippedColor, hatID: s.equippedHat, trailID: s.equippedTrail, trailTarget: trailTarget)
    }

    static func makeTrail(style: TrailStyle, color: SKColor) -> SKEmitterNode {
        let e = SKEmitterNode()
        e.particleBirthRate = 40
        e.particleLifetime = 0.9
        e.particleLifetimeRange = 0.3
        e.emissionAngle = -.pi / 2
        e.emissionAngleRange = 0.8
        e.particleSpeed = 50
        e.particleSpeedRange = 25
        e.particleAlpha = 0.95
        e.particleAlphaSpeed = -1.0
        e.particleScale = 0.35
        e.particleScaleRange = 0.15
        e.particleScaleSpeed = -0.2
        e.particleColorBlendFactor = 1
        e.particleBlendMode = Palette.glowBlend
        e.particleTexture = TextureFactory.glow
        e.particleColor = color

        switch style {
        case .sparks:
            e.particleTexture = TextureFactory.glow
            e.particleScale = 0.25
        case .hearts:
            e.particleTexture = TextureFactory.heart
            e.particleColor = SKColor(hex: 0xFF7BAE)
            e.particleBlendMode = .alpha
            e.particleRotationRange = 0.6
            e.particleScale = 0.45
        case .stars:
            e.particleTexture = TextureFactory.star
            e.particleColor = SKColor(hex: 0xFFE066)
            e.particleBlendMode = .alpha
            e.particleRotationSpeed = 2
            e.particleScale = 0.5
        case .bubbles:
            e.particleTexture = TextureFactory.softDot
            e.particleColor = SKColor(hex: 0x9FE6FF)
            e.particleAlpha = 0.6
            e.particleBlendMode = .alpha
            e.particleScale = 0.4
            e.particleScaleSpeed = 0.2
        case .confetti:
            e.particleTexture = TextureFactory.square
            e.particleBlendMode = .alpha
            e.particleColor = SKColor(hex: 0xFF8FC7)
            e.particleColorRedRange = 0.8
            e.particleColorGreenRange = 0.8
            e.particleColorBlueRange = 0.8
            e.particleRotationRange = .pi
            e.particleRotationSpeed = 4
            e.particleScale = 0.6
            e.particleBirthRate = 30
        case .fire:
            e.particleTexture = TextureFactory.glow
            e.particleBirthRate = 90
            e.particleLifetime = 0.5
            e.emissionAngleRange = 0.3
            e.particleSpeed = 120
            e.particleScale = 0.5
            e.particleScaleSpeed = -0.8
            let fire: [SKColor] = [SKColor(hex: 0xFFF3A0), SKColor(hex: 0xFFA030), SKColor(hex: 0xFF3B2E), SKColor(hex: 0x5A1A10)]
            e.particleColorSequence = SKKeyframeSequence(keyframeValues: fire, times: [0, 0.3, 0.65, 1])
            e.particleBlendMode = .add
        case .lightning:
            e.particleTexture = TextureFactory.square
            e.particleBirthRate = 60
            e.particleLifetime = 0.35
            e.emissionAngleRange = 2.5
            e.particleSpeed = 160
            e.particleScale = 0.7
            e.particleRotationRange = .pi
            e.particleColor = SKColor(hex: 0x9FEFFF)
            e.particleBlendMode = .add
        case .rainbow:
            e.particleTexture = TextureFactory.softDot
            e.particleBlendMode = .alpha
            e.particleBirthRate = 70
            e.emissionAngleRange = 0.25
            e.particleScale = 0.55
            let colors: [SKColor] = [SKColor(hex: 0xFF6B8B), SKColor(hex: 0xFFB45E), SKColor(hex: 0xFFE066),
                                     SKColor(hex: 0x7DF2C8), SKColor(hex: 0x7CC8FF), SKColor(hex: 0xB9A2FF)]
            let times: [NSNumber] = [0, 0.18, 0.36, 0.54, 0.72, 0.9]
            e.particleColorSequence = SKKeyframeSequence(keyframeValues: colors, times: times)
        }
        return e
    }

    // MARK: - Настроение

    func setMood(_ newMood: Mood) {
        mood = newMood
        switch newMood {
        case .happy:
            mouth.path = Shapes.smile(width: 8, depth: 4)
            eyes.yScale = 1
        case .wow:
            mouth.path = CGPath(ellipseIn: CGRect(x: -2.5, y: -4, width: 5, height: 6), transform: nil)
            eyes.yScale = 1.15
        case .ouch:
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -4, y: -1))
            p.addLine(to: CGPoint(x: -1.5, y: 1))
            p.addLine(to: CGPoint(x: 1.5, y: -1))
            p.addLine(to: CGPoint(x: 4, y: 1))
            mouth.path = p
        case .sleepy:
            mouth.path = Shapes.smile(width: 5, depth: 1.5)
            eyes.removeAction(forKey: "blink")
            eyes.yScale = 0.12
        }
    }

    func flashMood(_ temp: Mood, for seconds: TimeInterval = 0.7) {
        guard mood != .sleepy else { return }
        setMood(temp)
        removeAction(forKey: "moodBack")
        run(.sequence([.wait(forDuration: seconds), .run { [weak self] in
            guard let self = self, self.mood != .sleepy else { return }
            self.setMood(.happy)
        }]), withKey: "moodBack")
    }

    func wakeUp() {
        setMood(.happy)
        scheduleBlink()
    }

    // MARK: - Состояния

    func setShield(_ on: Bool) {
        guard shieldBubble.isHidden == on else { return }
        shieldBubble.isHidden = !on
        if on {
            shieldBubble.setScale(0.3)
            shieldBubble.run(.scale(to: 1, duration: 0.25))
            shieldBubble.run(.repeatForever(.sequence([.scale(to: 1.06, duration: 0.6), .scale(to: 0.97, duration: 0.6)])),
                             withKey: "pulse")
        } else {
            shieldBubble.removeAction(forKey: "pulse")
        }
    }

    func setGlowStrength(_ value: CGFloat) {
        let base: CGFloat = Theme.isDark ? 0.55 : 0.35
        glow.alpha = base * (0.4 + 0.6 * value.clamped(0, 1))
        glow.setScale(0.7 + 0.5 * value.clamped(0, 1))
    }

    func update(dt: TimeInterval, tilt: CGFloat, rainbowMode: Bool) {
        bobTime += dt
        content.position.y = sin(CGFloat(bobTime) * 4) * 2.5
        content.zRotation = content.zRotation.lerp(to: tilt, 0.15)

        if isRainbow || rainbowMode {
            hue += CGFloat(dt) * 0.35
            applyColor(SKColor.hue(hue, saturation: 0.55, brightness: 1))
        } else if body.fillColor != mainColor {
            applyColor(mainColor)
        }
    }

    func bounce() {
        content.removeAction(forKey: "bounce")
        content.run(.sequence([.scale(to: 1.25, duration: 0.08), .scale(to: 1, duration: 0.15)]), withKey: "bounce")
    }

    func wobble() {
        content.run(.sequence([
            .rotate(byAngle: 0.4, duration: 0.07),
            .rotate(byAngle: -0.8, duration: 0.12),
            .rotate(byAngle: 0.4, duration: 0.07)
        ]))
    }
}
