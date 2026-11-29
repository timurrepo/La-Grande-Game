//
//  WorkshopScene.swift
//  Мастерская нарядов: цвет Люми, шапочки и волшебные следы. Покупаются за огоньки.
//

import SpriteKit

final class WorkshopScene: BaseScene {
    private var kind: CosmeticKind = .color
    private var preview: Lumi?
    private var previewTrailLayer = SKNode()
    private var previewTime: TimeInterval = 0
    private var previewCenter: CGPoint = .zero

    override func build() {
        let contentTop = addHeader("Наряды", emoji: "🎀")
        let save = Save.shared
        let width = Layout.contentWidth(size, max: 560)

        _ = addWallet(at: CGPoint(x: size.width / 2, y: contentTop - 10 * s))

        // Примерочная
        previewCenter = CGPoint(x: size.width / 2, y: contentTop - 110 * s)
        let stage = SKShapeNode(ellipseOf: CGSize(width: 200 * s, height: 40 * s))
        stage.fillColor = Palette.textFaint
        stage.lineWidth = 0
        stage.position = previewCenter + CGPoint(x: 0, y: -70 * s)
        ui.addChild(stage)

        previewTrailLayer = SKNode()
        ui.addChild(previewTrailLayer)
        let lumi = Lumi()
        lumi.setScale(Layout.scale * 2)
        lumi.position = previewCenter
        lumi.applyCurrentLook(trailTarget: previewTrailLayer)
        ui.addChild(lumi)
        preview = lumi

        // Вкладки
        let tabsY = previewCenter.y - 120 * s
        let tabs: [(String, String, CosmeticKind)] = [("Цвет", "🎨", .color), ("Шапки", "🎩", .hat), ("Следы", "✨", .trail)]
        let tabWidth = min(130, (width / s - 20) / 3)
        for (i, t) in tabs.enumerated() {
            let selected = t.2 == kind
            let b = Button(t.0, icon: t.1, width: tabWidth, height: 46, color: selected ? Palette.pink : Palette.grey, fontSize: 15) { [weak self] in
                self?.kind = t.2
                self?.rebuild()
            }
            b.position = CGPoint(x: size.width / 2 + CGFloat(i - 1) * (tabWidth + 8) * s, y: tabsY)
            ui.addChild(b)
        }

        // Сетка товаров
        let items = Cosmetics.items(of: kind)
        let columns = Layout.isPad ? 4 : 3
        let cell = width / CGFloat(columns)
        let cellHeight = 150 * s
        let gridTop = tabsY - 36 * s
        let rows = Int(ceil(Double(items.count) / Double(columns)))
        let content = makeScroll(contentHeight: CGFloat(rows) * cellHeight + 20 * s, visibleTop: gridTop, visibleBottom: bottomY)

        for (i, item) in items.enumerated() {
            let col = i % columns
            let row = i / columns
            let x = size.width / 2 - width / 2 + cell * (CGFloat(col) + 0.5)
            let y = gridTop - cellHeight * (CGFloat(row) + 0.5)
            let owned = save.isUnlocked(item)
            let equipped = save.isEquipped(item)
            let w = cell - 10 * s
            let h = cellHeight - 10 * s

            let card = Panel(size: CGSize(width: w, height: h), color: Palette.panel,
                             stroke: equipped ? Palette.mint : Palette.panelStroke, radius: 20)
            card.position = CGPoint(x: x, y: y)
            content.addChild(card)

            let swatch = makeSwatch(item)
            swatch.position = CGPoint(x: 0, y: h * 0.22)
            card.addChild(swatch)

            let name = SKLabelNode.make(item.name, size: 13 * s, color: Palette.text, font: Fonts.bold)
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
                title = "✨ \(item.price)"
                color = save.lights >= item.price ? Palette.sun : Palette.grey
            }
            let b = Button(title, width: (w / s) - 16, height: 40, color: color, fontSize: 14) { [weak self] in
                self?.choose(item)
            }
            b.position = CGPoint(x: 0, y: -h / 2 + 30 * s)
            card.addChild(b)
        }
    }

    private func makeSwatch(_ item: Cosmetic) -> SKNode {
        switch item.kind {
        case .color:
            let node = SKNode()
            let circle = SKShapeNode(circleOfRadius: 24 * s)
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
            node.addChild(circle)
            return node
        case .hat, .trail:
            let label = SKLabelNode.emoji(item.emoji ?? "🚫", size: 40 * s)
            if item.emoji == nil { label.text = "🙂" }
            return label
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
            toast("Ура! Новый наряд: \(item.name)")
            _ = Badges.check(lastRunDistance: 0)
        } else {
            Haptics.warning()
            toast("Нужно ещё \(item.price - save.lights) ✨ — собери в полёте!")
            return
        }
        let offset = scrollContent?.position.y ?? 0
        rebuild()
        scrollContent?.position.y = offset.clamped(scrollMinY, scrollMaxY)
    }

    override func tick(dt: TimeInterval) {
        previewTime += dt
        guard let p = preview else { return }
        let t = CGFloat(previewTime)
        p.position = previewCenter + CGPoint(x: sin(t * 1.2) * 60 * s, y: sin(t * 2.4) * 8 * s)
        p.update(dt: dt, tilt: -cos(t * 1.2) * 0.25, rainbowMode: false)
    }
}
