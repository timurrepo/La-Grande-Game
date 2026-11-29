//
//  WorldNodes.swift
//  Фон миров с параллаксом, хвостик из друзей за Люми, игровой HUD и книжка-сказка.
//

import SpriteKit
import UIKit

// MARK: - Фон мира

final class WorldBackground: SKNode {
    private let skyA = SKSpriteNode()
    private let skyB = SKSpriteNode()
    private var showingA = true
    private var decor: [(node: SKNode, speed: CGFloat)] = []
    private var farClouds: [(node: SKNode, speed: CGFloat)] = []
    private var particles: SKEmitterNode?
    private var size: CGSize
    private(set) var world: World

    init(size: CGSize, world: World) {
        self.size = size
        self.world = world
        super.init()
        zPosition = Z.sky
        for s in [skyA, skyB] {
            s.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            addChild(s)
        }
        skyB.alpha = 0
        build(animated: false)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setWorld(_ newWorld: World, animated: Bool) {
        world = newWorld
        build(animated: animated)
    }

    func resize(_ newSize: CGSize) {
        size = newSize
        build(animated: false)
    }

    func refreshTheme() {
        build(animated: false)
    }

    private func build(animated: Bool) {
        let texture = TextureFactory.verticalGradient(top: world.skyTop, bottom: world.skyBottom)
        let incoming = showingA ? skyB : skyA
        let outgoing = showingA ? skyA : skyB
        incoming.texture = texture
        incoming.size = size
        incoming.position = CGPoint(x: size.width / 2, y: size.height / 2)
        outgoing.size = size
        outgoing.position = incoming.position
        incoming.zPosition = 0
        outgoing.zPosition = -1
        if animated {
            incoming.alpha = 0
            incoming.run(.fadeIn(withDuration: 1.5))
            outgoing.run(.sequence([.wait(forDuration: 1.5), .fadeAlpha(to: 0, duration: 0)]))
        } else {
            incoming.alpha = 1
            outgoing.alpha = 0
        }
        showingA.toggle()

        // Дальние облака
        for c in farClouds { c.node.removeFromParent() }
        farClouds.removeAll()
        let cloudCount = Layout.isPad ? 7 : 5
        for i in 0..<cloudCount {
            let w = CGFloat.rand(110, 220) * Layout.scale
            let cloud = SKShapeNode(path: Shapes.cloud(width: w, height: w * 0.5))
            cloud.fillColor = SKColor(white: 1, alpha: Theme.isDark ? 0.07 : 0.45)
            cloud.lineWidth = 0
            cloud.position = CGPoint(x: CGFloat.rand(0, size.width), y: size.height * CGFloat(i) / CGFloat(cloudCount))
            cloud.zPosition = 1
            addChild(cloud)
            farClouds.append((node: cloud as SKNode, speed: CGFloat.rand(0.1, 0.18)))
        }

        // Декор из эмодзи
        for d in decor { d.node.run(.sequence([.fadeOut(withDuration: animated ? 0.8 : 0), .removeFromParent()])) }
        decor.removeAll()
        let decorCount = Layout.isPad ? 12 : 8
        for i in 0..<decorCount {
            let node = makeDecor()
            node.position = CGPoint(x: CGFloat.rand(0, size.width),
                                    y: size.height * CGFloat(i) / CGFloat(decorCount) + CGFloat.rand(0, 60))
            if animated {
                node.alpha = 0
                node.run(.fadeAlpha(to: node.userData?["alpha"] as? CGFloat ?? 0.4, duration: 1.2))
            }
            addChild(node)
            decor.append((node: node, speed: CGFloat.rand(0.25, 0.45)))
        }

        particles?.removeFromParent()
        let p = makeParticles()
        p.position = CGPoint(x: size.width / 2, y: size.height + 20)
        p.particlePositionRange = CGVector(dx: size.width * 1.2, dy: 0)
        p.zPosition = 3
        p.advanceSimulationTime(6)
        addChild(p)
        particles = p
    }

    private func makeDecor() -> SKNode {
        let emoji = world.decorEmojis.randomElement() ?? "☁️"
        let label = SKLabelNode.emoji(emoji, size: CGFloat.rand(26, 52) * Layout.scale)
        let alpha = CGFloat.rand(0.25, 0.5)
        label.alpha = alpha
        label.userData = NSMutableDictionary(dictionary: ["alpha": alpha])
        label.zPosition = 2
        label.zRotation = CGFloat.rand(-0.3, 0.3)
        return label
    }

    private func makeParticles() -> SKEmitterNode {
        let e = SKEmitterNode()
        e.particleTexture = TextureFactory.softDot
        e.particleColor = world.particleColor
        e.particleColorBlendFactor = 1
        e.particleBlendMode = .alpha
        e.particleBirthRate = 6
        e.particleLifetime = 14
        e.emissionAngle = -.pi / 2
        e.emissionAngleRange = 0.4
        e.particleSpeed = 50 * Layout.scale
        e.particleSpeedRange = 20 * Layout.scale
        e.particleAlpha = 0.7
        e.particleAlphaRange = 0.3
        e.particleScale = 0.3 * Layout.scale
        e.particleScaleRange = 0.15
        switch world.decor {
        case .clouds:
            e.particleScale = 0.25 * Layout.scale
        case .candy:
            e.particleTexture = TextureFactory.square
            e.particleColorRedRange = 0.4
            e.particleColorGreenRange = 0.4
            e.particleColorBlueRange = 0.4
            e.particleRotationRange = .pi
            e.particleRotationSpeed = 2
            e.particleScale = 0.6 * Layout.scale
        case .sea:
            e.emissionAngle = .pi / 2
            e.particleSpeed = 60 * Layout.scale
            e.particleAlpha = 0.45
            e.particleScale = 0.45 * Layout.scale
            e.particleScaleSpeed = 0.02
        case .forest:
            e.particleTexture = TextureFactory.heart
            e.particleRotationRange = .pi * 2
            e.particleRotationSpeed = 1.5
            e.xAcceleration = 15
            e.particleScale = 0.5 * Layout.scale
        case .ice:
            e.particleBirthRate = 14
            e.xAcceleration = -6
            e.particleScale = 0.25 * Layout.scale
        case .space:
            e.particleTexture = TextureFactory.star
            e.particleBirthRate = 4
            e.particleRotationSpeed = 1
            e.particleSpeed = 30 * Layout.scale
            e.particleScale = 0.35 * Layout.scale
        }
        return e
    }

    func update(dt: TimeInterval, scroll: CGFloat) {
        for c in farClouds {
            c.node.position.y -= scroll * c.speed
            if c.node.position.y < -120 * Layout.scale {
                c.node.position.y = size.height + 120 * Layout.scale
                c.node.position.x = CGFloat.rand(0, size.width)
            }
        }
        for d in decor {
            d.node.position.y -= scroll * d.speed
            if d.node.position.y < -60 * Layout.scale {
                d.node.position.y = size.height + 60 * Layout.scale
                d.node.position.x = CGFloat.rand(0, size.width)
            }
        }
    }
}

// MARK: - Хвостик из друзей

final class FriendTrail: SKNode {
    private var history: [CGPoint] = []
    private var followers: [SKLabelNode] = []
    private let spacing = 9

    func setFriends(_ emojis: [String]) {
        followers.forEach { $0.removeFromParent() }
        followers.removeAll()
        for e in emojis.prefix(6) {
            let label = SKLabelNode.emoji(e, size: 28 * Layout.scale)
            label.zPosition = Z.companions
            addChild(label)
            followers.append(label)
            label.run(.repeatForever(.sequence([.rotate(toAngle: 0.12, duration: 0.3), .rotate(toAngle: -0.12, duration: 0.3)])))
        }
    }

    func addFriend(_ emoji: String, from point: CGPoint) {
        guard followers.count < 6 else { return }
        let label = SKLabelNode.emoji(emoji, size: 28 * Layout.scale)
        label.zPosition = Z.companions
        label.position = point
        label.setScale(0.2)
        label.run(.scale(to: 1, duration: 0.3))
        addChild(label)
        followers.append(label)
        label.run(.repeatForever(.sequence([.rotate(toAngle: 0.12, duration: 0.3), .rotate(toAngle: -0.12, duration: 0.3)])))
    }

    func update(lumiPosition: CGPoint, scroll: CGFloat) {
        for i in history.indices {
            history[i].y -= scroll
        }
        history.insert(lumiPosition, at: 0)
        let maxLength = (followers.count + 1) * spacing + 1
        if history.count > maxLength { history.removeLast(history.count - maxLength) }
        for (i, f) in followers.enumerated() {
            let idx = min(history.count - 1, (i + 1) * spacing)
            guard idx >= 0 else { continue }
            let target = history[idx] + CGPoint(x: 0, y: -14 * Layout.scale)
            f.position = f.position.lerp(to: target, 0.35)
        }
    }

    func cheer() {
        for (i, f) in followers.enumerated() {
            f.run(.sequence([.wait(forDuration: Double(i) * 0.06),
                             .moveBy(x: 0, y: 18 * Layout.scale, duration: 0.12),
                             .moveBy(x: 0, y: -18 * Layout.scale, duration: 0.12)]))
        }
    }
}

// MARK: - HUD

final class GameHUD: SKNode {
    private let lightBar: ProgressBar
    private let sunIcon = SKLabelNode.emoji("☀️", size: 24)
    private let distanceLabel = SKLabelNode.make("0 м", size: 22)
    private let lightsLabel = SKLabelNode.make("✨ 0", size: 17)
    private let friendsLabel = SKLabelNode.make("🐾 0", size: 17)
    private let worldChip = SKNode()
    private let worldLabel = SKLabelNode.make("", size: 14)
    private let keysNode = SKNode()
    private var keySlots: [SKShapeNode] = []
    private let powersLabel = SKLabelNode.make("", size: 18)
    private var pauseButton: IconButton!
    private var lastDistance = -1
    private var lastLights = -1
    private var lastFriends = -1
    private var lastPowers = ""
    private var lowWarned = false

    init(onPause: @escaping () -> Void) {
        lightBar = ProgressBar(width: 150 * Layout.scale, height: 18 * Layout.scale, color: Palette.sun)
        super.init()
        zPosition = Z.hud
        pauseButton = IconButton(icon: "⏸", caption: nil, diameter: 48, color: Palette.lavender, action: onPause)

        sunIcon.fontSize = 24 * Layout.scale
        distanceLabel.fontSize = 24 * Layout.scale
        distanceLabel.fontName = Fonts.title
        lightsLabel.fontSize = 17 * Layout.scale
        friendsLabel.fontSize = 17 * Layout.scale
        worldLabel.fontSize = 14 * Layout.scale
        powersLabel.fontSize = 18 * Layout.scale
        lightsLabel.horizontalAlignmentMode = .left
        friendsLabel.horizontalAlignmentMode = .right

        let nodes: [SKNode] = [lightBar, sunIcon, distanceLabel, lightsLabel, friendsLabel, worldChip, keysNode, powersLabel, pauseButton]
        nodes.forEach { addChild($0) }
        worldChip.addChild(worldLabel)

        for i in 0..<3 {
            let slot = SKShapeNode(path: Shapes.star(points: 5, outer: 16 * Layout.scale, inner: 7 * Layout.scale))
            slot.fillColor = Palette.textFaint
            slot.strokeColor = Palette.textSoft
            slot.lineWidth = 2
            slot.position = CGPoint(x: CGFloat(i - 1) * 40 * Layout.scale, y: 0)
            keysNode.addChild(slot)
            keySlots.append(slot)
        }
        keysNode.isHidden = true
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func layout(size: CGSize, insets: UIEdgeInsets) {
        let s = Layout.scale
        let top = size.height - max(insets.top, 16) - 28 * s
        let left = insets.left + 18 * s
        let right = size.width - insets.right - 18 * s

        sunIcon.position = CGPoint(x: left + 12 * s, y: top)
        lightBar.position = CGPoint(x: left + 32 * s + 75 * s, y: top)
        pauseButton.position = CGPoint(x: right - 24 * s, y: top)
        distanceLabel.position = CGPoint(x: (lightBar.position.x + 75 * s + pauseButton.position.x - 24 * s) / 2 + 10 * s, y: top)
        if size.width < 360 { distanceLabel.position.y = top - 64 * s }

        let row2 = top - 36 * s
        lightsLabel.position = CGPoint(x: left, y: row2)
        friendsLabel.position = CGPoint(x: right, y: row2)
        worldChip.position = CGPoint(x: size.width / 2, y: row2)
        keysNode.position = CGPoint(x: size.width / 2, y: row2 - 40 * s)
        powersLabel.position = CGPoint(x: size.width / 2, y: max(insets.bottom, 12) + 22 * s)
    }

    func refreshTheme() {
        distanceLabel.fontColor = Palette.text
        lightsLabel.fontColor = Palette.text
        friendsLabel.fontColor = Palette.text
        worldLabel.fontColor = Palette.text
        powersLabel.fontColor = Palette.text
        for slot in keySlots where slot.fillColor != SKColor(hex: 0xFFD84A) {
            slot.fillColor = Palette.textFaint
            slot.strokeColor = Palette.textSoft
        }
    }

    func setWorld(_ world: World, dream: Int) {
        worldLabel.text = dream > 1 ? "\(world.emoji) \(world.name) · сон \(dream)" : "\(world.emoji) \(world.name)"
        worldChip.children.filter { $0 !== worldLabel }.forEach { $0.removeFromParent() }
        let w = worldLabel.frame.width + 26 * Layout.scale
        let chip = SKShapeNode(rectOf: CGSize(width: w, height: 28 * Layout.scale), cornerRadius: 14 * Layout.scale)
        chip.fillColor = world.accent.withAlpha(0.35)
        chip.strokeColor = world.accent
        chip.lineWidth = 2
        chip.zPosition = -1
        worldChip.addChild(chip)
        worldChip.setScale(0.5)
        worldChip.run(.sequence([.scale(to: 1.15, duration: 0.15), .scale(to: 1, duration: 0.1)]))
    }

    func setLight(_ value: CGFloat) {
        lightBar.setValue(value)
        let low = value < 0.25
        lightBar.setColor(low ? Palette.peach : Palette.sun)
        if low && !lowWarned {
            lowWarned = true
            sunIcon.run(.repeatForever(.sequence([.scale(to: 1.3, duration: 0.25), .scale(to: 1, duration: 0.25)])), withKey: "warn")
        } else if !low && lowWarned {
            lowWarned = false
            sunIcon.removeAction(forKey: "warn")
            sunIcon.setScale(1)
        }
    }

    func setDistance(_ meters: Int) {
        guard meters != lastDistance else { return }
        lastDistance = meters
        distanceLabel.text = "\(meters) м"
    }

    func setLights(_ count: Int) {
        guard count != lastLights else { return }
        lastLights = count
        lightsLabel.text = "✨ \(count)"
    }

    func setFriends(_ count: Int) {
        guard count != lastFriends else { return }
        if lastFriends >= 0 {
            friendsLabel.run(.sequence([.scale(to: 1.4, duration: 0.1), .scale(to: 1, duration: 0.15)]))
        }
        lastFriends = count
        friendsLabel.text = "🐾 \(count)"
    }

    func showKeys(_ visible: Bool) {
        keysNode.isHidden = !visible
        if visible {
            for slot in keySlots {
                slot.fillColor = Palette.textFaint
                slot.strokeColor = Palette.textSoft
            }
            keysNode.setScale(0.3)
            keysNode.run(.scale(to: 1, duration: 0.25))
        }
    }

    func setKeys(_ count: Int) {
        for (i, slot) in keySlots.enumerated() {
            let filled = i < count
            let wasFilled = slot.fillColor == SKColor(hex: 0xFFD84A)
            slot.fillColor = filled ? SKColor(hex: 0xFFD84A) : Palette.textFaint
            slot.strokeColor = filled ? SKColor(hex: 0xC98A00) : Palette.textSoft
            if filled && !wasFilled {
                slot.run(.sequence([.scale(to: 1.6, duration: 0.12), .scale(to: 1, duration: 0.15)]))
            }
        }
    }

    func setPowers(_ text: String) {
        guard text != lastPowers else { return }
        lastPowers = text
        powersLabel.text = text
    }
}

// MARK: - Книжка-сказка

final class StoryOverlay: SKNode {
    private let chapter: Chapter
    private var page = 0
    private let onFinish: () -> Void
    private let panel: Panel
    private let artLabel: SKLabelNode
    private let textLabel: SKLabelNode
    private let titleLabel: SKLabelNode
    private let dots = SKNode()
    private var nextButton: Button!
    private let sceneSize: CGSize
    private var finished = false

    init(chapter: Chapter, size: CGSize, finalButton: String = "Полетели! 🚀", onFinish: @escaping () -> Void) {
        self.chapter = chapter
        self.onFinish = onFinish
        self.sceneSize = size
        let s = Layout.scale
        let width = Layout.contentWidth(size, max: 460)
        let height = min(size.height * 0.72, 520 * s)
        panel = Panel(size: CGSize(width: width, height: height), color: Palette.panel, stroke: Palette.sun, radius: 30)
        titleLabel = SKLabelNode.paragraph(chapter.title, size: 20 * s, width: width - 40 * s, color: Palette.sun, font: Fonts.title)
        artLabel = SKLabelNode.emoji("", size: 58 * s)
        textLabel = SKLabelNode.paragraph("", size: 19 * s, width: width - 50 * s, color: Palette.text, font: Fonts.body)
        super.init()
        zPosition = Z.modal
        isUserInteractionEnabled = false

        let dim = SKSpriteNode(color: Palette.overlay, size: size)
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        addChild(dim)

        panel.position = CGPoint(x: size.width / 2, y: size.height / 2)
        addChild(panel)

        titleLabel.position = CGPoint(x: 0, y: height / 2 - 40 * s)
        panel.addChild(titleLabel)
        artLabel.position = CGPoint(x: 0, y: height * 0.17)
        panel.addChild(artLabel)
        textLabel.position = CGPoint(x: 0, y: -height * 0.07)
        panel.addChild(textLabel)
        dots.position = CGPoint(x: 0, y: -height / 2 + 100 * s)
        panel.addChild(dots)

        nextButton = Button("Дальше ▶", width: 220, height: 56, color: Palette.sun, fontSize: 20) { [weak self] in
            self?.advance()
        }
        nextButton.position = CGPoint(x: 0, y: -height / 2 + 50 * s)
        panel.addChild(nextButton)

        self.finalButtonTitle = finalButton
        panel.popIn()
        showPage(animated: false)
    }

    private var finalButtonTitle = "Полетели!"

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func showPage(animated: Bool) {
        let p = chapter.pages[page]
        artLabel.text = p.art
        textLabel.text = p.text
        let last = page == chapter.pages.count - 1
        nextButton.setText(last ? finalButtonTitle : "Дальше ▶")
        nextButton.setColor(last ? Palette.mint : Palette.sun)

        dots.removeAllChildren()
        let n = chapter.pages.count
        for i in 0..<n {
            let dot = SKShapeNode(circleOfRadius: (i == page ? 6 : 4) * Layout.scale)
            dot.fillColor = i == page ? Palette.sun : Palette.textFaint
            dot.lineWidth = 0
            dot.position = CGPoint(x: (CGFloat(i) - CGFloat(n - 1) / 2) * 18 * Layout.scale, y: 0)
            dots.addChild(dot)
        }

        if animated {
            for node in [artLabel, textLabel] as [SKNode] {
                node.alpha = 0
                node.run(.fadeIn(withDuration: 0.25))
            }
            artLabel.setScale(0.6)
            artLabel.run(.sequence([.scale(to: 1.1, duration: 0.15), .scale(to: 1, duration: 0.1)]))
        }
        artLabel.removeAction(forKey: "float")
        artLabel.run(.repeatForever(.sequence([.moveBy(x: 0, y: 6 * Layout.scale, duration: 0.8),
                                               .moveBy(x: 0, y: -6 * Layout.scale, duration: 0.8)])), withKey: "float")
    }

    /// Нажатие в любом месте листает страницу.
    func handleTap(at point: CGPoint, in scene: SKScene) {
        advance()
    }

    private func advance() {
        guard !finished else { return }
        if page < chapter.pages.count - 1 {
            page += 1
            Haptics.tap()
            showPage(animated: true)
        } else {
            finished = true
            Save.shared.chaptersUnlocked = chapter.number
            run(.sequence([.fadeOut(withDuration: 0.25), .run { [weak self] in self?.onFinish() }, .removeFromParent()]))
        }
    }
}
