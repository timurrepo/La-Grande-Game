//
//  AlbumScene.swift
//  Альбом друзей и значков. Спасённого зверёнка можно взять с собой в полёт — у каждого своё волшебство.
//

import SpriteKit

final class AlbumScene: BaseScene {
    private enum Tab { case friends, badges }
    private var tab: Tab = .friends
    private var modal: SKNode?

    override func build() {
        modal?.removeFromParent()
        modal = nil
        let contentTop = addHeader("Друзья", emoji: "🐾")
        let width = Layout.contentWidth(size, max: 560)

        let tabY = contentTop - 14 * s
        let friendsTab = Button("Зверята", icon: "🐰", width: 160, height: 46,
                                color: tab == .friends ? Palette.pink : Palette.grey, fontSize: 16) { [weak self] in
            self?.tab = .friends
            self?.rebuild()
        }
        friendsTab.position = CGPoint(x: size.width / 2 - 88 * s, y: tabY)
        ui.addChild(friendsTab)
        let badgesTab = Button("Значки", icon: "🏅", width: 160, height: 46,
                               color: tab == .badges ? Palette.sun : Palette.grey, fontSize: 16) { [weak self] in
            self?.tab = .badges
            self?.rebuild()
        }
        badgesTab.position = CGPoint(x: size.width / 2 + 88 * s, y: tabY)
        ui.addChild(badgesTab)

        let gridTop = tabY - 40 * s
        switch tab {
        case .friends: buildFriends(top: gridTop, width: width)
        case .badges: buildBadges(top: gridTop, width: width)
        }
    }

    // MARK: Зверята

    private func buildFriends(top: CGFloat, width: CGFloat) {
        let save = Save.shared
        let columns = Layout.isPad ? 4 : 3
        let cell = width / CGFloat(columns)
        let cellHeight = cell * 1.12
        let rows = Int(ceil(Double(Friends.all.count) / Double(columns)))
        let content = makeScroll(contentHeight: CGFloat(rows) * cellHeight + 70 * s, visibleTop: top, visibleBottom: bottomY)

        let counter = SKLabelNode.make("Спасено: \(save.rescuedFriends.count) из \(Friends.all.count)", size: 15 * s,
                                       color: Palette.textSoft, font: Fonts.bold)
        counter.position = CGPoint(x: size.width / 2, y: top - 16 * s)
        content.addChild(counter)

        for (i, f) in Friends.all.enumerated() {
            let col = i % columns
            let row = i / columns
            let x = size.width / 2 - width / 2 + cell * (CGFloat(col) + 0.5)
            let y = top - 40 * s - cellHeight * (CGFloat(row) + 0.5)
            let found = save.rescuedFriends.contains(f.id)
            let isCompanion = save.companionID == f.id

            let card = Panel(size: CGSize(width: cell - 12 * s, height: cellHeight - 12 * s),
                             color: Palette.panel, stroke: isCompanion ? Palette.mint : Palette.panelStroke, radius: 20)
            card.position = CGPoint(x: x, y: y)
            content.addChild(card)

            let face = IconButton(icon: found ? f.emoji : "❔", caption: nil, diameter: min(80, (cell / s) * 0.55),
                                  color: found ? Worlds.world(forStep: f.worldIndex).accent.withAlpha(0.6) : Palette.textFaint) { [weak self] in
                self?.showFriend(f, found: found)
            }
            face.position = CGPoint(x: 0, y: 10 * s)
            card.addChild(face)

            let name = SKLabelNode.make(found ? f.name : "???", size: 12 * s, color: Palette.text, font: Fonts.bold)
            name.position = CGPoint(x: 0, y: -(cellHeight - 12 * s) / 2 + 18 * s)
            card.addChild(name)

            if isCompanion {
                let tag = SKLabelNode.emoji("⭐", size: 18 * s)
                tag.position = CGPoint(x: (cell - 12 * s) / 2 - 16 * s, y: (cellHeight - 12 * s) / 2 - 16 * s)
                card.addChild(tag)
            }
        }
    }

    private func showFriend(_ f: Friend, found: Bool) {
        let node = SKNode()
        node.zPosition = Z.modal
        let dim = SKSpriteNode(color: Palette.overlay, size: size)
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(dim)

        let width = Layout.contentWidth(size, max: 400)
        let height = 430 * s
        let panel = Panel(size: CGSize(width: width, height: height), color: Palette.panel, stroke: Palette.pink, radius: 30)
        panel.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(panel)

        let world = Worlds.world(forStep: f.worldIndex)
        let face = SKLabelNode.emoji(found ? f.emoji : "❔", size: 80 * s)
        face.position = CGPoint(x: 0, y: height / 2 - 75 * s)
        face.run(.repeatForever(.sequence([.rotate(toAngle: 0.12, duration: 0.5), .rotate(toAngle: -0.12, duration: 0.5)])))
        panel.addChild(face)

        let name = SKLabelNode.make(found ? f.name : "Кто же это?", size: 24 * s, color: Palette.text, font: Fonts.title)
        name.position = CGPoint(x: 0, y: height / 2 - 145 * s)
        panel.addChild(name)

        let home = SKLabelNode.make("\(world.emoji) Живёт: \(world.name)", size: 14 * s, color: Palette.textSoft, font: Fonts.body)
        home.position = CGPoint(x: 0, y: height / 2 - 175 * s)
        panel.addChild(home)

        let storyText = found ? f.story : "Этот зверёнок потерялся. Ищи его в пузыре в мире «\(world.name)»!"
        let story = SKLabelNode.paragraph(storyText, size: 15 * s, width: width - 40 * s, color: Palette.text, font: Fonts.body)
        story.position = CGPoint(x: 0, y: 10 * s)
        panel.addChild(story)

        if found {
            let perk = SKLabelNode.paragraph("✨ " + f.perk.text, size: 15 * s, width: width - 40 * s, color: Palette.mint, font: Fonts.bold)
            perk.position = CGPoint(x: 0, y: -60 * s)
            panel.addChild(perk)

            let isCompanion = Save.shared.companionID == f.id
            let take = Button(isCompanion ? "Уже летит с тобой" : "Взять в полёт", icon: isCompanion ? "⭐" : "🤝",
                              width: 260, height: 56, color: isCompanion ? Palette.grey : Palette.mint, fontSize: 18) { [weak self] in
                Save.shared.companionID = f.id
                Haptics.success()
                self?.toast("\(f.emoji) \(f.name) полетит с тобой!")
                self?.rebuild()
            }
            take.isEnabled = !isCompanion
            take.position = CGPoint(x: 0, y: -height / 2 + 100 * s)
            panel.addChild(take)
        }

        let close = Button("Закрыть", width: 180, height: 46, color: Palette.lavender, fontSize: 17) { [weak self] in
            self?.modal?.removeFromParent()
            self?.modal = nil
        }
        close.position = CGPoint(x: 0, y: -height / 2 + 40 * s)
        panel.addChild(close)

        panel.popIn()
        addChild(node)
        modal = node
    }

    // MARK: Значки

    private func buildBadges(top: CGFloat, width: CGFloat) {
        let earned = Save.shared.badges
        let columns = Layout.isPad ? 4 : 3
        let cell = width / CGFloat(columns)
        let cellHeight = cell * 1.15
        let rows = Int(ceil(Double(Badges.all.count) / Double(columns)))
        let content = makeScroll(contentHeight: CGFloat(rows) * cellHeight + 70 * s, visibleTop: top, visibleBottom: bottomY)

        let counter = SKLabelNode.make("Получено: \(earned.count) из \(Badges.all.count)", size: 15 * s,
                                       color: Palette.textSoft, font: Fonts.bold)
        counter.position = CGPoint(x: size.width / 2, y: top - 16 * s)
        content.addChild(counter)

        for (i, b) in Badges.all.enumerated() {
            let col = i % columns
            let row = i / columns
            let x = size.width / 2 - width / 2 + cell * (CGFloat(col) + 0.5)
            let y = top - 40 * s - cellHeight * (CGFloat(row) + 0.5)
            let has = earned.contains(b.id)
            let w = cell - 12 * s
            let h = cellHeight - 12 * s
            let card = Panel(size: CGSize(width: w, height: h), color: Palette.panel,
                             stroke: has ? Palette.sun : Palette.panelStroke, radius: 18)
            card.position = CGPoint(x: x, y: y)
            card.alpha = has ? 1 : 0.6
            content.addChild(card)

            let icon = SKLabelNode.emoji(has ? b.emoji : "🔒", size: min(40 * s, w * 0.35))
            icon.position = CGPoint(x: 0, y: h * 0.2)
            card.addChild(icon)
            let title = SKLabelNode.paragraph(b.title, size: 12 * s, width: w - 10 * s, color: Palette.text, font: Fonts.bold)
            title.position = CGPoint(x: 0, y: -h * 0.08)
            card.addChild(title)
            let text = SKLabelNode.paragraph(b.text, size: 10 * s, width: w - 12 * s, color: Palette.textSoft, font: Fonts.body)
            text.position = CGPoint(x: 0, y: -h * 0.3)
            card.addChild(text)
        }
    }

    override func handleTap(at point: CGPoint) {
        if let m = modal {
            pressButton(at: point, inside: m)
            return
        }
        super.handleTap(at: point)
    }
}
