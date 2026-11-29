//
//  MenuScene.swift
//  Главное меню: неоновый логотип, Люми с командой, «В БОЙ!», ежедневные задания и все разделы.
//

import SpriteKit

final class MenuScene: BaseScene {
    private var hero: Lumi?
    private var orbiters: [SKLabelNode] = []
    private var time: TimeInterval = 0
    private var heroCenter: CGPoint = .zero

    override var skyTop: SKColor { Theme.isDark ? SKColor(hex: 0x120B33) : SKColor(hex: 0x9ED8FF) }
    override var skyBottom: SKColor { Theme.isDark ? SKColor(hex: 0x4A1F7A) : SKColor(hex: 0xFFD6EC) }

    override func build() {
        let save = Save.shared
        let cx = size.width / 2
        let h = size.height
        orbiters.removeAll()

        // Верхняя панель
        _ = addWallet(at: CGPoint(x: insets.left + 80 * s, y: topY))
        let themeButton = IconButton(icon: Theme.mode.icon, caption: nil, diameter: 44, color: Palette.lavender) {
            Theme.mode = Theme.mode.next
        }
        themeButton.position = CGPoint(x: size.width - insets.right - 32 * s, y: topY)
        ui.addChild(themeButton)
        let vibro = IconButton(icon: save.hapticsOn ? "📳" : "🔕", caption: nil, diameter: 44, color: Palette.sky) { [weak self] in
            Save.shared.hapticsOn.toggle()
            self?.rebuild()
        }
        vibro.position = CGPoint(x: size.width - insets.right - 86 * s, y: topY)
        ui.addChild(vibro)

        // Логотип
        let logoY = h * 0.83
        let logoSize = min(78 * s, size.width / 4.6)
        let logo = SKLabelNode.make("LUMI", size: logoSize, color: Palette.sun, font: Fonts.title)
        logo.position = CGPoint(x: cx, y: logoY)
        let glow = SKLabelNode.make("LUMI", size: logoSize, color: Palette.pink.withAlpha(0.6), font: Fonts.title)
        glow.position = CGPoint(x: 4 * s, y: -4 * s)
        glow.zPosition = -1
        logo.addChild(glow)
        logo.run(.repeatForever(.sequence([
            .wait(forDuration: 2.2),
            .group([.scale(to: 1.08, duration: 0.08), .rotate(toAngle: 0.04, duration: 0.08)]),
            .group([.scale(to: 1, duration: 0.1), .rotate(toAngle: 0, duration: 0.1)])
        ])))
        ui.addChild(logo)
        let tagline = SKLabelNode.make("ПРОТИВ ГРАФА СКУКОТЕНЯ", size: 16 * s, color: Palette.text, font: Fonts.title)
        tagline.position = CGPoint(x: cx, y: logoY - logoSize * 0.68)
        ui.addChild(tagline)

        // Герой и команда
        heroCenter = CGPoint(x: cx, y: h * 0.6)
        let lumi = Lumi()
        lumi.position = heroCenter
        lumi.setScale(Layout.scale * 2)
        lumi.applyCurrentLook(trailTarget: ui)
        ui.addChild(lumi)
        hero = lumi
        for f in Friends.all where save.rescuedFriends.contains(f.id) {
            let label = SKLabelNode.emoji(f.emoji, size: 26 * s)
            ui.addChild(label)
            orbiters.append(label)
        }

        // Рекорд
        let record = SKLabelNode.make("🏆 \(save.bestScore)   🔥 ×\(save.bestCombo)   👹 \(save.bossesBeaten)",
                                      size: 15 * s, color: Palette.text, font: Fonts.bold)
        record.position = CGPoint(x: cx, y: heroCenter.y - 78 * s)
        ui.addChild(record)

        // В бой
        let playY = h * 0.38
        let play = Button("В БОЙ!", icon: "⚔️", width: 270, height: 72, color: Palette.berry, fontSize: 30) { [weak self] in
            self?.play()
        }
        play.position = CGPoint(x: cx, y: playY)
        play.run(.repeatForever(.sequence([.scale(to: 1.05, duration: 0.5), .scale(to: 1, duration: 0.5)])))
        ui.addChild(play)

        // Задания дня
        let board = save.missions
        let cardWidth = Layout.contentWidth(size, max: 460)
        let cardHeight = 112 * s
        let card = Panel(size: CGSize(width: cardWidth, height: cardHeight), color: Palette.panel, stroke: Palette.sun, radius: 20)
        card.position = CGPoint(x: cx, y: playY - 100 * s)
        ui.addChild(card)
        let cardTitle = SKLabelNode.make("📋 ЗАДАНИЯ ДНЯ", size: 13 * s, color: Palette.sun, font: Fonts.title)
        cardTitle.position = CGPoint(x: 0, y: cardHeight / 2 - 16 * s)
        card.addChild(cardTitle)
        for (i, m) in board.list.enumerated() {
            let progress = min(m.progress, m.target)
            let text = m.done ? "✅ \(m.text)" : "\(m.icon) \(m.text)  \(progress)/\(m.target)"
            let l = SKLabelNode.make(text, size: 13 * s, color: m.done ? Palette.mint : Palette.text, font: Fonts.body)
            l.horizontalAlignmentMode = .left
            l.position = CGPoint(x: -cardWidth / 2 + 16 * s, y: cardHeight / 2 - 40 * s - CGFloat(i) * 22 * s)
            card.addChild(l)
            let reward = SKLabelNode.make("+\(m.reward)✨", size: 12 * s, color: Palette.sun, font: Fonts.bold)
            reward.horizontalAlignmentMode = .right
            reward.position = CGPoint(x: cardWidth / 2 - 14 * s, y: l.position.y)
            card.addChild(reward)
        }

        // Разделы
        let sections: [(String, String, SKColor, () -> Void)] = [
            ("🗺", "Карта", Palette.mint, { [weak self] in self?.open(MapScene.self) }),
            ("📖", "Сюжет", Palette.peach, { [weak self] in self?.open(BookScene.self) }),
            ("🤝", "Команда", Palette.pink, { [weak self] in self?.open(AlbumScene.self) }),
            ("🔧", "Прокачка", Palette.sun, { [weak self] in self?.open(WorkshopScene.self) }),
            ("🎨", "Небо", Palette.sky, { [weak self] in self?.open(SkyCanvasScene.self) })
        ]
        let rowWidth = Layout.contentWidth(size, max: 520)
        let stepX = rowWidth / CGFloat(sections.count)
        let diameter = min(64, stepX / s - 10)
        let rowY = max(bottomY + 40 * s, card.position.y - cardHeight / 2 - 60 * s)
        for (i, item) in sections.enumerated() {
            let b = IconButton(icon: item.0, caption: item.1, diameter: diameter, color: item.2, action: item.3)
            b.position = CGPoint(x: cx - rowWidth / 2 + stepX * (CGFloat(i) + 0.5), y: rowY)
            ui.addChild(b)
        }

        if save.canClaimGift {
            let gift = Button("Бонус дня", icon: "🎁", width: 170, height: 44, color: Palette.mint, fontSize: 15) { [weak self] in
                self?.claimGift()
            }
            gift.position = CGPoint(x: cx, y: playY + 66 * s)
            gift.wiggleForever()
            ui.addChild(gift)
        }
    }

    private func play() {
        if Save.shared.bestWorldStep > 0 {
            SceneRouter.go(to: MapScene(size: size), from: self)
        } else {
            SceneRouter.go(to: GameScene(size: size, startStep: 0), from: self)
        }
    }

    private func open(_ type: BaseScene.Type) {
        SceneRouter.go(to: type.init(size: size), from: self)
    }

    private func claimGift() {
        let amount = Save.shared.claimGift()
        guard amount > 0 else { return }
        addChild(FX.confetti(at: CGPoint(x: size.width / 2, y: size.height * 0.4), count: 90))
        Haptics.success()
        toast("🎁 Бонус дня: +\(amount) искр!")
        _ = Badges.check()
        rebuild()
    }

    override func tick(dt: TimeInterval) {
        time += dt
        let t = CGFloat(time)
        if let hero = hero {
            hero.position = CGPoint(x: heroCenter.x + sin(t * 1.1) * 40 * s, y: heroCenter.y + sin(t * 2.2) * 8 * s)
            hero.update(dt: dt, tilt: -cos(t * 1.1) * 0.3, rainbowMode: false)
        }
        let n = CGFloat(max(orbiters.count, 1))
        for (i, o) in orbiters.enumerated() {
            let a = t * 0.8 + CGFloat(i) / n * 2 * .pi
            let rx = min(size.width * 0.4, 180 * s)
            o.position = CGPoint(x: heroCenter.x + cos(a) * rx, y: heroCenter.y + sin(a) * 45 * s)
            o.zPosition = sin(a) > 0 ? Z.lumi - 1 : Z.lumi + 1
        }
    }
}
