//
//  MenuScene.swift
//  Главное меню: неоновый логотип, Люми с командой, «В БОЙ!», ежедневные задания и все разделы.
//

import SpriteKit
import UIKit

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
        let logoY = h * 0.85
        let logoSize = min(78 * s, size.width / 4.6)
        let logo = SKLabelNode.make("LA GRANDE", size: logoSize * 0.62, color: Palette.sun, font: Fonts.title)
        logo.position = CGPoint(x: cx, y: logoY)
        let glow = SKLabelNode.make("LA GRANDE", size: logoSize * 0.62, color: Palette.pink.withAlpha(0.6), font: Fonts.title)
        glow.position = CGPoint(x: 4 * s, y: -4 * s)
        glow.zPosition = -1
        logo.addChild(glow)
        logo.run(.repeatForever(.sequence([
            .wait(forDuration: 2.2),
            .group([.scale(to: 1.08, duration: 0.08), .rotate(toAngle: 0.04, duration: 0.08)]),
            .group([.scale(to: 1, duration: 0.1), .rotate(toAngle: 0, duration: 0.1)])
        ])))
        ui.addChild(logo)
        let tagline = SKLabelNode.make("ОТКРЫТЫЙ МИР · КРЕАТИВ · ЭКШЕН", size: 16 * s, color: Palette.text, font: Fonts.title)
        tagline.position = CGPoint(x: cx, y: logoY - logoSize * 0.68)
        ui.addChild(tagline)

        // Герой и команда
        heroCenter = CGPoint(x: cx, y: h * 0.63)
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
        record.position = CGPoint(x: cx, y: heroCenter.y - 62 * s)
        ui.addChild(record)

        // Главный режим — 3D-город
        let playY = h * 0.45
        let play = Button("ГРАНДЕ-СИТИ 3D", icon: "🌆", width: 300, height: 72, color: Palette.berry, fontSize: 24) { [weak self] in
            self?.present3D(CityGameViewController())
        }
        play.position = CGPoint(x: cx, y: playY)
        play.run(.repeatForever(.sequence([.scale(to: 1.04, duration: 0.6), .scale(to: 1, duration: 0.6)])))
        ui.addChild(play)

        // Остальные режимы
        let modes: [(String, String, SKColor, () -> Void)] = [
            ("Креатив", "🛠", Palette.mint, { [weak self] in self?.present3D(CreatorViewController()) }),
            ("Шутер", "⚔️", Palette.peach, { [weak self] in self?.playShooter() }),
            ("Неон 2D", "🏙", Palette.sky, { [weak self] in
                guard let self = self else { return }
                SceneRouter.go(to: CityScene(size: self.size), from: self)
            }),
            ("Кубоград", "⛏", Palette.lavender, { [weak self] in
                guard let self = self else { return }
                SceneRouter.go(to: BlockWorldScene(size: self.size), from: self)
            })
        ]
        let modesWidth = Layout.contentWidth(size, max: 520)
        let modeStep = modesWidth / CGFloat(modes.count)
        for (i, m) in modes.enumerated() {
            let b = Button(m.0, icon: m.1, width: modeStep / s - 8, height: 52, color: m.2, fontSize: 13, action: m.3)
            b.position = CGPoint(x: cx - modesWidth / 2 + modeStep * (CGFloat(i) + 0.5), y: playY - 76 * s)
            ui.addChild(b)
        }

        // Разделы
        let sections: [(String, String, SKColor, () -> Void)] = [
            ("🗺", "Карта", Palette.mint, { [weak self] in self?.open(MapScene.self) }),
            ("📖", "Сюжет", Palette.peach, { [weak self] in self?.open(BookScene.self) }),
            ("🤝", "Команда", Palette.pink, { [weak self] in self?.open(AlbumScene.self) }),
            ("🔧", "Прокачка", Palette.sun, { [weak self] in self?.open(WorkshopScene.self) }),
            ("🎨", "Небо", Palette.sky, { [weak self] in self?.open(SkyCanvasScene.self) }),
            ("📋", "Задания", Palette.berry, { [weak self] in self?.showMissions() })
        ]
        let rowWidth = Layout.contentWidth(size, max: 520)
        let stepX = rowWidth / CGFloat(sections.count)
        let diameter = min(64, stepX / s - 10)
        let rowY = max(bottomY + 40 * s, playY - 190 * s)
        for (i, item) in sections.enumerated() {
            let b = IconButton(icon: item.0, caption: item.1, diameter: diameter, color: item.2, action: item.3)
            b.position = CGPoint(x: cx - rowWidth / 2 + stepX * (CGFloat(i) + 0.5), y: rowY)
            ui.addChild(b)
        }

        if save.canClaimGift {
            let gift = Button("Бонус", icon: "🎁", width: 130, height: 40, color: Palette.mint, fontSize: 15) { [weak self] in
                self?.claimGift()
            }
            gift.position = CGPoint(x: insets.left + 100 * s, y: topY - 52 * s)
            gift.wiggleForever()
            ui.addChild(gift)
        }
    }

    private var modal: SKNode?

    private func showMissions() {
        modal?.removeFromParent()
        let board = Save.shared.missions
        let node = SKNode()
        node.zPosition = Z.modal
        let dim = SKSpriteNode(color: Palette.overlay, size: size)
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(dim)
        let width = Layout.contentWidth(size, max: 440)
        let height = 300 * s
        let panel = Panel(size: CGSize(width: width, height: height), color: Palette.panel, stroke: Palette.sun)
        panel.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(panel)
        let title = SKLabelNode.make("📋 ЗАДАНИЯ ДНЯ", size: 22 * s, color: Palette.sun, font: Fonts.main)
        title.position = CGPoint(x: 0, y: height / 2 - 36 * s)
        panel.addChild(title)
        for (i, m) in board.list.enumerated() {
            let y = height / 2 - 84 * s - CGFloat(i) * 46 * s
            let progress = min(m.progress, m.target)
            let line = SKLabelNode.make(m.done ? "✅ \(m.text)" : "\(m.icon) \(m.text)", size: 15 * s,
                                        color: m.done ? Palette.mint : Palette.text, font: Fonts.main)
            line.horizontalAlignmentMode = .left
            line.position = CGPoint(x: -width / 2 + 18 * s, y: y + 8 * s)
            panel.addChild(line)
            let bar = ProgressBar(width: width - 120 * s, height: 8 * s, color: m.done ? Palette.mint : Palette.sun)
            bar.setValue(CGFloat(progress) / CGFloat(max(1, m.target)))
            bar.position = CGPoint(x: -60 * s + 18 * s, y: y - 12 * s)
            panel.addChild(bar)
            let reward = SKLabelNode.make("+\(m.reward)✨", size: 14 * s, color: Palette.sun, font: Fonts.main)
            reward.horizontalAlignmentMode = .right
            reward.position = CGPoint(x: width / 2 - 16 * s, y: y - 2 * s)
            panel.addChild(reward)
        }
        let close = Button("Ок", width: 160, height: 48, color: Palette.lavender, fontSize: 18) { [weak self] in
            self?.modal?.removeFromParent()
            self?.modal = nil
        }
        close.position = CGPoint(x: 0, y: -height / 2 + 36 * s)
        panel.addChild(close)
        panel.popIn()
        addChild(node)
        modal = node
    }

    override func handleTap(at point: CGPoint) {
        if let m = modal {
            pressButton(at: point, inside: m)
            return
        }
        super.handleTap(at: point)
    }

    private func present3D(_ vc: UIViewController) {
        vc.modalPresentationStyle = .fullScreen
        view?.window?.rootViewController?.present(vc, animated: true)
    }

    private func playShooter() {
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
