//
//  MenuScene.swift
//  Главный экран: прыгающее название, Люми с друзьями, большая кнопка «Играть» и все разделы.
//

import SpriteKit

final class MenuScene: BaseScene {
    private var hero: Lumi?
    private var orbiters: [SKLabelNode] = []
    private var time: TimeInterval = 0
    private var heroCenter: CGPoint = .zero

    override func build() {
        let save = Save.shared
        let cx = size.width / 2
        let h = size.height
        orbiters.removeAll()

        // Верхняя панель: кошелёк, тема, вибрация
        _ = addWallet(at: CGPoint(x: insets.left + 80 * s, y: topY))

        let themeButton = IconButton(icon: Theme.mode.icon, caption: nil, diameter: 46, color: Palette.lavender) {
            Theme.mode = Theme.mode.next
        }
        themeButton.position = CGPoint(x: size.width - insets.right - 34 * s, y: topY)
        ui.addChild(themeButton)

        let vibroButton = IconButton(icon: save.hapticsOn ? "📳" : "🔕", caption: nil, diameter: 46, color: Palette.sky) { [weak self] in
            Save.shared.hapticsOn.toggle()
            self?.rebuild()
        }
        vibroButton.position = CGPoint(x: size.width - insets.right - 92 * s, y: topY)
        ui.addChild(vibroButton)

        // Название
        let titleY = h * 0.8
        let title = "Люми"
        let letterSize = min(84 * s, size.width / 4.2)
        let colors = [Palette.sun, Palette.pink, Palette.mint, Palette.sky]
        var totalWidth: CGFloat = 0
        var letters: [SKLabelNode] = []
        for ch in title {
            let l = SKLabelNode.make(String(ch), size: letterSize, color: colors[letters.count % colors.count], font: Fonts.title)
            letters.append(l)
            totalWidth += l.frame.width
        }
        var x = cx - totalWidth / 2
        for (i, l) in letters.enumerated() {
            l.position = CGPoint(x: x + l.frame.width / 2, y: titleY)
            x += l.frame.width
            let shadow = SKLabelNode.make(l.text ?? "", size: letterSize, color: Palette.shadow, font: Fonts.title)
            shadow.position = CGPoint(x: 3 * s, y: -5 * s)
            shadow.zPosition = -1
            l.addChild(shadow)
            l.run(.repeatForever(.sequence([
                .wait(forDuration: Double(i) * 0.15),
                .moveBy(x: 0, y: 10 * s, duration: 0.35),
                .moveBy(x: 0, y: -10 * s, duration: 0.35),
                .wait(forDuration: 1.6 - Double(i) * 0.15)
            ])))
            ui.addChild(l)
        }
        let subtitle = SKLabelNode.make("✨ Страна Снов ✨", size: 22 * s, color: Palette.text, font: Fonts.bold)
        subtitle.position = CGPoint(x: cx, y: titleY - letterSize * 0.75)
        ui.addChild(subtitle)

        // Люми и друзья вокруг
        heroCenter = CGPoint(x: cx, y: h * 0.54)
        let lumi = Lumi()
        lumi.position = heroCenter
        lumi.setScale(Layout.scale * 2.2)
        lumi.applyCurrentLook(trailTarget: ui)
        ui.addChild(lumi)
        hero = lumi

        let rescued = Friends.all.filter { save.rescuedFriends.contains($0.id) }
        for f in rescued {
            let label = SKLabelNode.emoji(f.emoji, size: 30 * s)
            label.zPosition = Z.companions
            ui.addChild(label)
            orbiters.append(label)
        }

        // Большая кнопка «Играть»
        let playY = h * 0.3
        let play = Button("Играть!", icon: "🚀", width: 270, height: 74, color: Palette.sun, fontSize: 30) { [weak self] in
            self?.play()
        }
        play.position = CGPoint(x: cx, y: playY)
        play.run(.repeatForever(.sequence([.scale(to: 1.05, duration: 0.6), .scale(to: 1, duration: 0.6)])))
        ui.addChild(play)

        // Разделы
        let sections: [(String, String, SKColor, () -> Void)] = [
            ("🗺", "Карта", Palette.mint, { [weak self] in self?.open(MapScene.self) }),
            ("📖", "Сказки", Palette.peach, { [weak self] in self?.open(BookScene.self) }),
            ("🐾", "Друзья", Palette.pink, { [weak self] in self?.open(AlbumScene.self) }),
            ("🎀", "Наряды", Palette.lavender, { [weak self] in self?.open(WorkshopScene.self) }),
            ("🎨", "Небо", Palette.sky, { [weak self] in self?.open(SkyCanvasScene.self) })
        ]
        let rowWidth = Layout.contentWidth(size, max: 520)
        let stepX = rowWidth / CGFloat(sections.count)
        let diameter = min(70, stepX / s - 8)
        let rowY = max(bottomY + 50 * s, playY - 120 * s)
        for (i, item) in sections.enumerated() {
            let b = IconButton(icon: item.0, caption: item.1, diameter: diameter, color: item.2, action: item.3)
            b.position = CGPoint(x: cx - rowWidth / 2 + stepX * (CGFloat(i) + 0.5), y: rowY)
            ui.addChild(b)
        }

        // Ежедневный подарок
        if save.canClaimGift {
            let gift = Button("Подарок дня!", icon: "🎁", width: 200, height: 48, color: Palette.pink, fontSize: 17) { [weak self] in
                self?.claimGift()
            }
            gift.position = CGPoint(x: cx, y: playY + 70 * s)
            gift.wiggleForever()
            ui.addChild(gift)
        } else if save.bestDistance > 0 {
            let best = SKLabelNode.make("Рекорд: \(save.bestDistance) м  ·  Друзей: \(save.rescuedFriends.count)/\(Friends.all.count)",
                                        size: 15 * s, color: Palette.textSoft, font: Fonts.body)
            best.position = CGPoint(x: cx, y: playY + 62 * s)
            ui.addChild(best)
        }
    }

    private func play() {
        let save = Save.shared
        if save.bestWorldStep > 0 {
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
        addChild(FX.confetti(at: CGPoint(x: size.width / 2, y: size.height * 0.35), count: 90))
        Haptics.success()
        toast("🎁 Подарок: +\(amount) огоньков!")
        _ = Badges.check(lastRunDistance: 0)
        rebuild()
    }

    override func tick(dt: TimeInterval) {
        time += dt
        let t = CGFloat(time)
        if let hero = hero {
            hero.position = CGPoint(x: heroCenter.x + sin(t * 0.9) * 30 * s, y: heroCenter.y + sin(t * 1.8) * 10 * s)
            hero.update(dt: dt, tilt: -cos(t * 0.9) * 0.2, rainbowMode: false)
        }
        let n = CGFloat(max(orbiters.count, 1))
        for (i, o) in orbiters.enumerated() {
            let a = t * 0.6 + CGFloat(i) / n * 2 * .pi
            let rx = min(size.width * 0.38, 170 * s)
            o.position = CGPoint(x: heroCenter.x + cos(a) * rx, y: heroCenter.y + sin(a) * 60 * s)
            o.zPosition = sin(a) > 0 ? Z.lumi - 1 : Z.lumi + 1
        }
    }
}
