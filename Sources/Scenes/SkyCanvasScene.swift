//
//  SkyCanvasScene.swift
//  Звёздное небо — творческий режим. Ребёнок нажимает на небо и зажигает звёзды,
//  звёзды соединяются в созвездия, всё сохраняется. Можно загадать желание на падающую звезду.
//

import SpriteKit

final class SkyCanvasScene: BaseScene {
    private static let starColors: [SKColor] = [
        SKColor(hex: 0xFFE066), SKColor(hex: 0xFF8FC7), SKColor(hex: 0x7DF2C8),
        SKColor(hex: 0x7CC8FF), SKColor(hex: 0xC2A8FF), SKColor(hex: 0xFFFFFF)
    ]
    private static let maxStars = 400

    private var stars: [CanvasStar] = []
    private var currentColor = 0
    private var currentGroup = 0
    private let canvas = SKNode()
    private let linesLayer = SKNode()
    private var canvasRect: CGRect = .zero
    private var counterLabel: SKLabelNode?
    private var colorRings: [SKShapeNode] = []

    override var skyTop: SKColor { SKColor(hex: 0x0B0824) }
    override var skyBottom: SKColor { SKColor(hex: 0x2B1A5C) }

    override func build() {
        stars = Save.shared.canvasStars
        currentGroup = (stars.map { $0.group }.max() ?? -1) + 1
        if let last = stars.last { currentGroup = last.group }

        let contentTop = addHeader("Звёздное небо", emoji: "🎨")
        let toolbarHeight = 150 * s
        canvasRect = CGRect(x: insets.left + 10 * s, y: bottomY + toolbarHeight,
                            width: size.width - insets.left - insets.right - 20 * s,
                            height: contentTop - 20 * s - (bottomY + toolbarHeight))

        let frame = SKShapeNode(rect: canvasRect, cornerRadius: 24 * s)
        frame.strokeColor = SKColor(white: 1, alpha: 0.25)
        frame.lineWidth = 2
        frame.fillColor = SKColor(white: 1, alpha: 0.03)
        ui.addChild(frame)

        canvas.removeAllChildren()
        linesLayer.removeAllChildren()
        canvas.removeFromParent()
        linesLayer.removeFromParent()
        ui.addChild(linesLayer)
        ui.addChild(canvas)

        let hint = SKLabelNode.make(stars.isEmpty ? "Нажимай на небо — зажигай звёзды!" : "",
                                    size: 16 * s, color: SKColor(white: 1, alpha: 0.6), font: Fonts.bold)
        hint.position = CGPoint(x: canvasRect.midX, y: canvasRect.midY)
        hint.name = "hint"
        ui.addChild(hint)

        for star in stars { drawStar(star, animated: false) }
        redrawLines()
        buildToolbar()
    }

    private func buildToolbar() {
        let y1 = bottomY + 110 * s
        let y2 = bottomY + 40 * s
        let width = Layout.contentWidth(size, max: 520)
        colorRings.removeAll()

        let n = SkyCanvasScene.starColors.count
        let stepX = width / CGFloat(n)
        for (i, c) in SkyCanvasScene.starColors.enumerated() {
            let b = IconButton(icon: "⭐", caption: nil, diameter: min(52, stepX / s - 8), color: c.withAlpha(0.8)) { [weak self] in
                self?.currentColor = i
                self?.refreshColorRings()
            }
            b.position = CGPoint(x: size.width / 2 - width / 2 + stepX * (CGFloat(i) + 0.5), y: y1)
            ui.addChild(b)
            let ring = SKShapeNode(circleOfRadius: min(52 * s, stepX - 8 * s) / 2 + 6 * s)
            ring.strokeColor = .white
            ring.lineWidth = 3
            ring.fillColor = .clear
            ring.position = b.position
            ui.addChild(ring)
            colorRings.append(ring)
        }
        refreshColorRings()

        let actions: [(String, String, SKColor, () -> Void)] = [
            ("Новое", "✨", Palette.mint, { [weak self] in self?.newConstellation() }),
            ("Назад", "↩️", Palette.sky, { [weak self] in self?.undo() }),
            ("Желание", "🌠", Palette.pink, { [weak self] in self?.shootingStar() }),
            ("Стереть", "🧽", Palette.grey, { [weak self] in self?.clearAll() })
        ]
        let aStep = width / CGFloat(actions.count)
        for (i, a) in actions.enumerated() {
            let b = Button(a.0, icon: a.1, width: aStep / s - 8, height: 48, color: a.2, fontSize: 13, action: a.3)
            b.position = CGPoint(x: size.width / 2 - width / 2 + aStep * (CGFloat(i) + 0.5), y: y2)
            ui.addChild(b)
        }

        let counter = SKLabelNode.make("", size: 13 * s, color: SKColor(white: 1, alpha: 0.6), font: Fonts.body)
        counter.position = CGPoint(x: canvasRect.maxX - 50 * s, y: canvasRect.maxY - 20 * s)
        ui.addChild(counter)
        counterLabel = counter
        updateCounter()
    }

    private func refreshColorRings() {
        for (i, r) in colorRings.enumerated() {
            r.isHidden = i != currentColor
        }
    }

    private func updateCounter() {
        counterLabel?.text = "⭐ \(stars.count)"
    }

    // MARK: - Рисование

    override func handleTap(at point: CGPoint) {
        if pressButton(at: point) { return }
        guard canvasRect.insetBy(dx: 8 * s, dy: 8 * s).contains(point) else { return }
        guard stars.count < SkyCanvasScene.maxStars else {
            toast("Небо уже полное! Нажми «Стереть» 🧽")
            return
        }
        let nx = Double((point.x - canvasRect.minX) / canvasRect.width)
        let ny = Double((point.y - canvasRect.minY) / canvasRect.height)
        let star = CanvasStar(x: nx, y: ny, color: currentColor, size: Int.random(in: 0...2), group: currentGroup)
        stars.append(star)
        drawStar(star, animated: true)
        redrawLines()
        save()
        Haptics.tap()
        ui.childNode(withName: "hint")?.run(.fadeOut(withDuration: 0.3))
        if stars.count == 15 {
            _ = Badges.check(lastRunDistance: 0)
            toast("🏅 Значок «Звездочёт»!")
        }
    }

    private func position(of star: CanvasStar) -> CGPoint {
        CGPoint(x: canvasRect.minX + CGFloat(star.x) * canvasRect.width,
                y: canvasRect.minY + CGFloat(star.y) * canvasRect.height)
    }

    private func drawStar(_ star: CanvasStar, animated: Bool) {
        let color = SkyCanvasScene.starColors[star.color % SkyCanvasScene.starColors.count]
        let sizes: [CGFloat] = [10, 14, 19]
        let base = sizes[star.size % 3] * s
        let node = SKNode()
        node.position = position(of: star)

        let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: base * 4, height: base * 4))
        glow.color = color
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.7
        node.addChild(glow)

        let shape = SKShapeNode(path: Shapes.star(points: 5, outer: base, inner: base * 0.45))
        shape.fillColor = color
        shape.strokeColor = .white
        shape.lineWidth = 1
        node.addChild(shape)

        glow.run(.repeatForever(.sequence([
            .fadeAlpha(to: 0.35, duration: Double.rand(0.8, 1.6)),
            .fadeAlpha(to: 0.8, duration: Double.rand(0.8, 1.6))
        ])))
        shape.run(.repeatForever(.rotate(byAngle: 0.5, duration: Double.rand(3, 6))))

        if animated {
            node.setScale(0)
            node.run(.sequence([.scale(to: 1.5, duration: 0.12), .scale(to: 1, duration: 0.12)]))
            canvas.addChild(FX.burst(at: node.position, color: color, count: 10, power: 0.6))
        }
        canvas.addChild(node)
    }

    private func redrawLines() {
        linesLayer.removeAllChildren()
        var groups: [Int: [CanvasStar]] = [:]
        for star in stars { groups[star.group, default: []].append(star) }
        for (_, list) in groups where list.count > 1 {
            let path = CGMutablePath()
            path.move(to: position(of: list[0]))
            for star in list.dropFirst() { path.addLine(to: position(of: star)) }
            let line = SKShapeNode(path: path)
            let color = SkyCanvasScene.starColors[list[0].color % SkyCanvasScene.starColors.count]
            line.strokeColor = color.withAlpha(0.45)
            line.lineWidth = 2 * s
            line.lineCap = .round
            line.lineJoin = .round
            linesLayer.addChild(line)
        }
    }

    private func save() {
        Save.shared.canvasStars = stars
        updateCounter()
    }

    // MARK: - Кнопки

    private func newConstellation() {
        let maxGroup = stars.map { $0.group }.max() ?? -1
        currentGroup = maxGroup + 1
        toast("✨ Начинаем новое созвездие!")
    }

    private func undo() {
        guard !stars.isEmpty else { return }
        stars.removeLast()
        save()
        canvas.removeAllChildren()
        for star in stars { drawStar(star, animated: false) }
        redrawLines()
    }

    private var clearArmed = false

    private func clearAll() {
        guard !stars.isEmpty else { return }
        if !clearArmed {
            clearArmed = true
            toast("Нажми «Стереть» ещё раз, чтобы очистить небо")
            run(.sequence([.wait(forDuration: 3), .run { [weak self] in self?.clearArmed = false }]))
            return
        }
        clearArmed = false
        stars.removeAll()
        currentGroup = 0
        save()
        for node in canvas.children {
            node.run(.sequence([.group([.fadeOut(withDuration: 0.4), .scale(to: 0, duration: 0.4)]), .removeFromParent()]))
        }
        linesLayer.run(.fadeOut(withDuration: 0.3)) { [weak self] in
            self?.linesLayer.removeAllChildren()
            self?.linesLayer.alpha = 1
        }
    }

    private func shootingStar() {
        let start = CGPoint(x: canvasRect.minX - 20 * s, y: canvasRect.maxY - CGFloat.rand(0, canvasRect.height * 0.3))
        let end = CGPoint(x: canvasRect.maxX + 40 * s, y: start.y - canvasRect.height * 0.5)
        let star = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 40 * s, height: 40 * s))
        star.blendMode = .add
        star.position = start
        star.zPosition = Z.effects
        let tail = Lumi.makeTrail(style: .stars, color: .white)
        tail.particleBirthRate = 120
        tail.targetNode = self
        star.addChild(tail)
        addChild(star)
        star.run(.sequence([.move(to: end, duration: 1.2), .removeFromParent()]))
        Haptics.light()
        let wishes = [
            "Загадай желание! 🌠",
            "Пусть сбудется самое доброе!",
            "Звезда услышала тебя ✨",
            "Желание полетело к Фонарю!"
        ]
        run(.sequence([.wait(forDuration: 0.6), .run { [weak self] in
            self?.toast(wishes.randomElement() ?? "✨")
        }]))
    }
}
