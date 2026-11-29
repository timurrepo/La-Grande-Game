//
//  MapScene.swift
//  Карта Страны Снов: извилистая тропинка из миров. Можно начать полёт с любого открытого мира.
//

import SpriteKit

final class MapScene: BaseScene {
    private var marker: SKLabelNode?

    override func build() {
        let contentTop = addHeader("Карта миров", emoji: "🗺")
        let save = Save.shared
        let unlockedUpTo = save.bestWorldStep
        let total = max(Worlds.all.count, unlockedUpTo + 2)
        let spacing = 150 * s
        let visibleTop = contentTop - 10 * s
        let visibleBottom = bottomY
        let contentHeight = CGFloat(total) * spacing + 120 * s
        let content = makeScroll(contentHeight: contentHeight, visibleTop: visibleTop, visibleBottom: visibleBottom)

        let amplitude = min(size.width * 0.28, 200 * s)
        func point(_ i: Int) -> CGPoint {
            CGPoint(x: size.width / 2 + sin(CGFloat(i) * 1.3) * amplitude,
                    y: visibleTop - 90 * s - CGFloat(i) * spacing)
        }

        // Тропинка из точек
        for i in 0..<(total - 1) {
            let a = point(i)
            let b = point(i + 1)
            let dots = 9
            for k in 1..<dots {
                let t = CGFloat(k) / CGFloat(dots)
                let p = a.lerp(to: b, t)
                let dot = SKShapeNode(circleOfRadius: 4 * s)
                dot.fillColor = i < unlockedUpTo ? Palette.sun : Palette.textFaint
                dot.lineWidth = 0
                dot.position = p
                content.addChild(dot)
            }
        }

        for i in 0..<total {
            let world = Worlds.world(forStep: i)
            let open = i <= unlockedUpTo
            let p = point(i)
            let node = SKNode()
            node.position = p
            content.addChild(node)

            let color = open ? world.accent : Palette.grey
            let button = IconButton(icon: open ? world.emoji : "🔒", caption: nil, diameter: 92, color: color) { [weak self] in
                self?.start(at: i, open: open)
            }
            node.addChild(button)

            let dream = Worlds.dreamNumber(forStep: i)
            let name = SKLabelNode.make(open ? world.name : "???", size: 16 * s, color: Palette.text, font: Fonts.title)
            let side: CGFloat = p.x > size.width / 2 ? -1 : 1
            name.horizontalAlignmentMode = side > 0 ? .left : .right
            name.position = CGPoint(x: side * 58 * s, y: 8 * s)
            node.addChild(name)
            let sub = SKLabelNode.make("Круг \(dream) · босс \(Bosses.info(forStep: i).emoji)", size: 13 * s, color: Palette.textSoft, font: Fonts.body)
            sub.horizontalAlignmentMode = name.horizontalAlignmentMode
            sub.position = CGPoint(x: side * 58 * s, y: -14 * s)
            node.addChild(sub)

            let friends = Friends.friends(inWorld: world.index)
            let found = friends.filter { save.rescuedFriends.contains($0.id) }
            let faces = friends.map { found.contains($0) ? $0.emoji : "❔" }.joined(separator: " ")
            let fl = SKLabelNode.make(faces, size: 16 * s, color: Palette.text, font: Fonts.body)
            fl.horizontalAlignmentMode = name.horizontalAlignmentMode
            fl.position = CGPoint(x: side * 58 * s, y: -36 * s)
            node.addChild(fl)

            if i == unlockedUpTo {
                let here = SKLabelNode.emoji("🐛", size: 34 * s)
                here.position = CGPoint(x: 0, y: 64 * s)
                node.addChild(here)
                here.run(.repeatForever(.sequence([.moveBy(x: 0, y: 10 * s, duration: 0.4), .moveBy(x: 0, y: -10 * s, duration: 0.4)])))
                marker = here
                button.run(.repeatForever(.sequence([.scale(to: 1.08, duration: 0.5), .scale(to: 1, duration: 0.5)])))
                // Прокручиваем к текущему миру
                let wanted = (CGFloat(i) * spacing - (visibleTop - visibleBottom) * 0.4).clamped(scrollMinY, scrollMaxY)
                content.position.y = wanted
            }
        }

        let hint = SKLabelNode.make("Выбери мир для старта", size: 14 * s, color: Palette.textSoft, font: Fonts.body)
        hint.position = CGPoint(x: size.width / 2, y: bottomY - 8 * s)
        hint.zPosition = Z.hud
        ui.addChild(hint)
    }

    private func start(at step: Int, open: Bool) {
        guard open else {
            toast("🔒 Сначала победи босса прошлого мира!")
            Haptics.warning()
            return
        }
        SceneRouter.go(to: GameScene(size: size, startStep: step), from: self)
    }
}
