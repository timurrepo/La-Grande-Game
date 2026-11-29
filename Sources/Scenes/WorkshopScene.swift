//
//  WorkshopScene.swift
//  Мастерская: прокачка (урон, скорострельность, жизни, магнит, рывок, супер-удар) и скины.
//

import SpriteKit

final class WorkshopScene: BaseScene {
    private enum Tab { case upgrades, color, hat, trail }
    private var tab: Tab = .upgrades
    private var preview: Lumi?
    private var previewLayer = SKNode()
    private var previewTime: TimeInterval = 0
    private var previewCenter: CGPoint = .zero

    override func build() {
        let contentTop = addHeader("Мастерская", emoji: "🔧")
        let width = Layout.contentWidth(size, max: 560)
        _ = addWallet(at: CGPoint(x: size.width / 2, y: contentTop - 8 * s))

        previewCenter = CGPoint(x: size.width / 2, y: contentTop - 85 * s)
        previewLayer = SKNode()
        ui.addChild(previewLayer)
        let lumi = Lumi()
        lumi.setScale(Layout.scale * 1.6)
        lumi.position = previewCenter
        lumi.applyCurrentLook(trailTarget: previewLayer)
        ui.addChild(lumi)
        preview = lumi

        let tabsY = previewCenter.y - 72 * s
        let tabs: [(String, String, Tab)] = [("Сила", "💪", .upgrades), ("Цвет", "🎨", .color), ("Голова", "😎", .hat), ("След", "✨", .trail)]
        let tabWidth = min(120, (width / s - 24) / 4)
        for (i, t) in tabs.enumerated() {
            let selected = t.2 == tab
            let b = Button(t.0, icon: t.1, width: tabWidth, height: 44, color: selected ? Palette.berry : Palette.grey, fontSize: 13) { [weak self] in
                self?.tab = t.2
                self?.rebuild()
            }
            b.position = CGPoint(x: size.width / 2 + (CGFloat(i) - 1.5) * (tabWidth + 6) * s, y: tabsY)
            ui.addChild(b)
        }

        let gridTop = tabsY - 32 * s
        switch tab {
        case .upgrades: buildUpgrades(top: gridTop, width: width)
        case .color: buildCosmetics(.color, top: gridTop, width: width)
        case .hat: buildCosmetics(.hat, top: gridTop, width: width)
        case .trail: buildCosmetics(.trail, top: gridTop, width: width)
        }
    }

    // MARK: - Прокачка

    private func buildUpgrades(top: CGFloat, width: CGFloat) {
        let save = Save.shared
        let rowHeight = 84 * s
        let list = UpgradeKind.allCases
        let content = makeScroll(contentHeight: CGFloat(list.count) * rowHeight + 20 * s, visibleTop: top, visibleBottom: bottomY)
        for (i, u) in list.enumerated() {
            let y = top - rowHeight * (CGFloat(i) + 0.5)
            let level = save.level(u)
            let card = Panel(size: CGSize(width: width, height: rowHeight - 8 * s), color: Palette.panel, stroke: Palette.panelStroke, radius: 18)
            card.position = CGPoint(x: size.width / 2, y: y)
            content.addChild(card)

            let left = -width / 2 + 14 * s
            let icon = SKLabelNode.emoji(u.icon, size: 30 * s)
            icon.position = CGPoint(x: left + 18 * s, y: 0)
            card.addChild(icon)
            let title = SKLabelNode.make(u.title, size: 16 * s, color: Palette.text, font: Fonts.title)
            title.horizontalAlignmentMode = .left
            title.position = CGPoint(x: left + 44 * s, y: 14 * s)
            card.addChild(title)
            let info = SKLabelNode.make(u.info, size: 11 * s, color: Palette.textSoft, font: Fonts.body)
            info.horizontalAlignmentMode = .left
            info.position = CGPoint(x: left + 44 * s, y: -4 * s)
            card.addChild(info)
            let pips = String(repeating: "▰", count: level) + String(repeating: "▱", count: u.maxLevel - level)
            let pipLabel = SKLabelNode.make(pips, size: 12 * s, color: Palette.sun, font: Fonts.bold)
            pipLabel.horizontalAlignmentMode = .left
            pipLabel.position = CGPoint(x: left + 44 * s, y: -22 * s)
            card.addChild(pipLabel)

            let maxed = level >= u.maxLevel
            let price = u.cost(forLevel: level)
            let can = save.lights >= price
            let b = Button(maxed ? "MAX" : "✨\(price)", width: 92, height: 44,
                           color: maxed ? Palette.grey : (can ? Palette.sun : Palette.grey), fontSize: 15) { [weak self] in
                self?.buyUpgrade(u)
            }
            b.isEnabled = !maxed
            b.position = CGPoint(x: width / 2 - 58 * s, y: 0)
            card.addChild(b)
        }
    }

    private func buyUpgrade(_ u: UpgradeKind) {
        let save = Save.shared
        let price = u.cost(forLevel: save.level(u))
        if save.upgrade(u) {
            Haptics.success()
            addChild(FX.burst(at: previewCenter, color: Palette.sun, count: 40, power: 1.3))
            toast("\(u.icon) \(u.title): уровень \(save.level(u))!")
            _ = Badges.check()
            keepScroll { self.rebuild() }
        } else {
            Haptics.warning()
            toast("Не хватает \(price - save.lights) ✨ — фарми в бою!")
        }
    }

    // MARK: - Скины

    private func buildCosmetics(_ kind: CosmeticKind, top: CGFloat, width: CGFloat) {
        let save = Save.shared
        let items = Cosmetics.items(of: kind)
        let columns = Layout.isPad ? 4 : 3
        let cell = width / CGFloat(columns)
        let cellHeight = 140 * s
        let rows = Int(ceil(Double(items.count) / Double(columns)))
        let content = makeScroll(contentHeight: CGFloat(rows) * cellHeight + 20 * s, visibleTop: top, visibleBottom: bottomY)

        for (i, item) in items.enumerated() {
            let col = i % columns
            let row = i / columns
            let x = size.width / 2 - width / 2 + cell * (CGFloat(col) + 0.5)
            let y = top - cellHeight * (CGFloat(row) + 0.5)
            let owned = save.isUnlocked(item)
            let equipped = save.isEquipped(item)
            let w = cell - 10 * s
            let h = cellHeight - 10 * s
            let card = Panel(size: CGSize(width: w, height: h), color: Palette.panel,
                             stroke: equipped ? Palette.mint : Palette.panelStroke, radius: 18)
            card.position = CGPoint(x: x, y: y)
            content.addChild(card)

            let swatch = makeSwatch(item)
            swatch.position = CGPoint(x: 0, y: h * 0.22)
            card.addChild(swatch)
            let name = SKLabelNode.make(item.name, size: 12 * s, color: Palette.text, font: Fonts.bold)
            name.position = CGPoint(x: 0, y: -h * 0.06)
            card.addChild(name)

            let title: String
            let color: SKColor
            if equipped {
                title = "Надето ✓"
                color = Palette.mint
            } else if owned {
                title = "Надеть"
                color = Palette.sky
            } else {
                title = "✨\(item.price)"
                color = save.lights >= item.price ? Palette.sun : Palette.grey
            }
            let b = Button(title, width: (w / s) - 14, height: 38, color: color, fontSize: 13) { [weak self] in
                self?.choose(item)
            }
            b.position = CGPoint(x: 0, y: -h / 2 + 28 * s)
            card.addChild(b)
        }
    }

    private func makeSwatch(_ item: Cosmetic) -> SKNode {
        switch item.kind {
        case .color:
            let circle = SKShapeNode(circleOfRadius: 22 * s)
            circle.lineWidth = 3
            circle.strokeColor = Palette.panelStroke
            if let c = item.color {
                circle.fillColor = c
            } else {
                circle.fillColor = Palette.pink
                circle.run(.repeatForever(.customAction(withDuration: 3) { node, t in
                    (node as? SKShapeNode)?.fillColor = SKColor.hue(t / 3)
                }))
            }
            return circle
        case .hat, .trail:
            return SKLabelNode.emoji(item.emoji ?? "🙂", size: 36 * s)
        }
    }

    private func choose(_ item: Cosmetic) {
        let save = Save.shared
        if save.isUnlocked(item) {
            save.equip(item)
            Haptics.tap()
        } else if save.buy(item) {
            save.equip(item)
            Haptics.success()
            addChild(FX.confetti(at: previewCenter, count: 70))
            toast("😎 Новый скин: \(item.name)")
            _ = Badges.check()
        } else {
            Haptics.warning()
            toast("Не хватает \(item.price - save.lights) ✨")
            return
        }
        keepScroll { self.rebuild() }
    }

    private func keepScroll(_ action: () -> Void) {
        let offset = scrollContent?.position.y ?? 0
        action()
        scrollContent?.position.y = offset.clamped(scrollMinY, scrollMaxY)
    }

    override func tick(dt: TimeInterval) {
        previewTime += dt
        guard let p = preview else { return }
        let t = CGFloat(previewTime)
        p.position = previewCenter + CGPoint(x: sin(t * 1.4) * 70 * s, y: sin(t * 2.8) * 6 * s)
        p.update(dt: dt, tilt: -cos(t * 1.4) * 0.3, rainbowMode: false)
    }
}
