//
//  UIComponents.swift
//  Большие мягкие кнопки, панели, всплывающие сообщения, полоски — удобно для маленьких пальчиков.
//

import SpriteKit
import UIKit

// MARK: - Кнопка

final class Button: SKNode {
    private let shadowNode: SKShapeNode
    private let background: SKShapeNode
    private var label: SKLabelNode?
    private var iconLabel: SKLabelNode?
    private let action: () -> Void
    private(set) var size: CGSize

    var isEnabled = true {
        didSet { alpha = isEnabled ? 1 : 0.45 }
    }

    /// Кнопка с текстом и (необязательно) эмодзи-иконкой слева.
    init(_ text: String,
         icon: String? = nil,
         width: CGFloat = 240,
         height: CGFloat = 60,
         color: SKColor = Palette.sun,
         textColor: SKColor? = nil,
         fontSize: CGFloat = 22,
         action: @escaping () -> Void) {
        let w = width * Layout.scale
        let h = height * Layout.scale
        let sz = CGSize(width: w, height: h)
        size = sz
        let radius = min(h / 2, 22 * Layout.scale)

        shadowNode = SKShapeNode(rectOf: sz, cornerRadius: radius)
        shadowNode.fillColor = color.mixed(with: .black, 0.3)
        shadowNode.lineWidth = 0
        shadowNode.position = CGPoint(x: 0, y: -5 * Layout.scale)

        background = SKShapeNode(rectOf: sz, cornerRadius: radius)
        background.fillColor = color
        background.strokeColor = color.mixed(with: .white, 0.4)
        background.lineWidth = 2

        self.action = action
        super.init()
        addChild(shadowNode)
        addChild(background)

        let ink = textColor ?? Button.ink(on: color)
        if !text.isEmpty {
            let l = SKLabelNode.make(text, size: fontSize * Layout.scale, color: ink, font: Fonts.title)
            addChild(l)
            label = l
        }
        if let icon = icon {
            let i = SKLabelNode.emoji(icon, size: fontSize * 1.15 * Layout.scale)
            addChild(i)
            iconLabel = i
        }
        layoutContent()
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    static func ink(on color: SKColor) -> SKColor {
        let c = color.rgba
        let luminance = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
        return luminance > 0.6 ? SKColor(hex: 0x3A2E5C) : .white
    }

    private func layoutContent() {
        if let l = label, let i = iconLabel {
            let gap = 8 * Layout.scale
            let total = i.frame.width + gap + l.frame.width
            i.position = CGPoint(x: -total / 2 + i.frame.width / 2, y: 0)
            l.position = CGPoint(x: -total / 2 + i.frame.width + gap + l.frame.width / 2, y: 0)
        } else {
            label?.position = .zero
            iconLabel?.position = .zero
        }
    }

    func setText(_ text: String) {
        label?.text = text
        layoutContent()
    }

    func setColor(_ color: SKColor) {
        background.fillColor = color
        background.strokeColor = color.mixed(with: .white, 0.4)
        shadowNode.fillColor = color.mixed(with: .black, 0.3)
        label?.fontColor = Button.ink(on: color)
    }

    func trigger() {
        guard isEnabled else { return }
        Haptics.tap()
        removeAction(forKey: "press")
        run(.sequence([.scale(to: 0.9, duration: 0.06), .scale(to: 1.05, duration: 0.08), .scale(to: 1, duration: 0.06)]),
            withKey: "press")
        action()
    }

    func wiggleForever() {
        run(.repeatForever(.sequence([
            .wait(forDuration: 2),
            .rotate(toAngle: 0.05, duration: 0.08),
            .rotate(toAngle: -0.05, duration: 0.1),
            .rotate(toAngle: 0, duration: 0.08)
        ])))
    }
}

/// Круглая кнопка-иконка с подписью снизу (для меню).
final class IconButton: SKNode {
    private let circle: SKShapeNode
    private let action: () -> Void
    private let caption: SKLabelNode?

    init(icon: String, caption text: String?, diameter: CGFloat = 76, color: SKColor, action: @escaping () -> Void) {
        let d = diameter * Layout.scale
        circle = SKShapeNode(circleOfRadius: d / 2)
        circle.fillColor = color
        circle.strokeColor = color.mixed(with: .white, 0.45)
        circle.lineWidth = 3
        self.action = action
        if let text = text {
            let c = SKLabelNode.make(text, size: 13 * Layout.scale, color: Palette.text, font: Fonts.bold)
            c.position = CGPoint(x: 0, y: -d / 2 - 14 * Layout.scale)
            caption = c
        } else {
            caption = nil
        }
        super.init()
        let shadow = SKShapeNode(circleOfRadius: d / 2)
        shadow.fillColor = color.mixed(with: .black, 0.3)
        shadow.lineWidth = 0
        shadow.position = CGPoint(x: 0, y: -4 * Layout.scale)
        addChild(shadow)
        addChild(circle)
        let iconLabel = SKLabelNode.emoji(icon, size: d * 0.45)
        addChild(iconLabel)
        if let c = caption { addChild(c) }
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func trigger() {
        Haptics.tap()
        removeAction(forKey: "press")
        run(.sequence([.scale(to: 0.88, duration: 0.06), .scale(to: 1.08, duration: 0.08), .scale(to: 1, duration: 0.06)]),
            withKey: "press")
        action()
    }
}

extension SKScene {
    /// Находит кнопку под пальцем (поднимаясь по иерархии узлов). Возвращает true, если нажали.
    @discardableResult
    func pressButton(at point: CGPoint, inside root: SKNode? = nil) -> Bool {
        for node in nodes(at: point) {
            if let root = root, !node.inParentHierarchy(root) { continue }
            var current: SKNode? = node
            while let c = current {
                if c.isHidden || c.alpha < 0.05 { break }
                if let b = c as? Button, b.isEnabled {
                    b.trigger()
                    return true
                }
                if let b = c as? IconButton {
                    b.trigger()
                    return true
                }
                current = c.parent
            }
        }
        return false
    }
}

// MARK: - Панель

final class Panel: SKNode {
    let size: CGSize

    init(size: CGSize, color: SKColor = Palette.panel, stroke: SKColor = Palette.panelStroke, radius: CGFloat = 26) {
        self.size = size
        super.init()
        let r = radius * Layout.scale
        let shadow = SKShapeNode(rectOf: size, cornerRadius: r)
        shadow.fillColor = Palette.shadow
        shadow.lineWidth = 0
        shadow.position = CGPoint(x: 0, y: -6 * Layout.scale)
        addChild(shadow)
        let bg = SKShapeNode(rectOf: size, cornerRadius: r)
        bg.fillColor = color
        bg.strokeColor = stroke
        bg.lineWidth = 3
        addChild(bg)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func popIn() {
        setScale(0.6)
        alpha = 0
        run(.group([
            .sequence([.scale(to: 1.05, duration: 0.18), .scale(to: 1, duration: 0.1)]),
            .fadeIn(withDuration: 0.18)
        ]))
    }
}

// MARK: - Полоска прогресса

final class ProgressBar: SKNode {
    private let fill: SKSpriteNode
    private let width: CGFloat
    private(set) var value: CGFloat = 1

    init(width: CGFloat, height: CGFloat, color: SKColor, background: SKColor = Palette.textFaint) {
        self.width = width
        let bg = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: height / 2)
        bg.fillColor = background
        bg.lineWidth = 0
        fill = SKSpriteNode(color: color, size: CGSize(width: width - 4, height: height - 4))
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: -width / 2 + 2, y: 0)
        super.init()
        addChild(bg)
        let crop = SKCropNode()
        let mask = SKShapeNode(rectOf: CGSize(width: width - 4, height: height - 4), cornerRadius: (height - 4) / 2)
        mask.fillColor = .white
        mask.lineWidth = 0
        crop.maskNode = mask
        crop.addChild(fill)
        addChild(crop)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setValue(_ v: CGFloat) {
        value = v.clamped(0, 1)
        fill.xScale = value
    }

    func setColor(_ c: SKColor) {
        fill.color = c
    }
}

// MARK: - Всплывающие тексты и баннеры

enum Popups {
    static func floating(_ text: String, at p: CGPoint, color: SKColor, size: CGFloat = 18) -> SKLabelNode {
        let label = SKLabelNode.make(text, size: size * Layout.scale, color: color, font: Fonts.title)
        label.position = p
        label.zPosition = Z.effects + 1
        label.setScale(0.5)
        label.run(.sequence([
            .group([
                .moveBy(x: 0, y: 60 * Layout.scale, duration: 0.9),
                .sequence([.scale(to: 1.1, duration: 0.12), .scale(to: 1, duration: 0.1)]),
                .sequence([.wait(forDuration: 0.5), .fadeOut(withDuration: 0.4)])
            ]),
            .removeFromParent()
        ]))
        return label
    }

    static func banner(_ title: String, subtitle: String?, emoji: String?, in size: CGSize, color: SKColor) -> SKNode {
        let s = Layout.scale
        let node = SKNode()
        node.zPosition = Z.banner
        node.position = CGPoint(x: size.width / 2, y: size.height * 0.62)
        let width = Layout.contentWidth(size, max: 440)
        var titleText = title
        if let e = emoji { titleText = e + "  " + title }
        let t = SKLabelNode.make(titleText, size: 22 * s, color: color, font: Fonts.title)
        if t.frame.width > width - 30 * s { t.setScale((width - 30 * s) / t.frame.width) }
        var subLabel: SKLabelNode?
        if let sub = subtitle {
            let l = SKLabelNode.paragraph(sub, size: 14 * s, width: width - 36 * s, color: Palette.textSoft, font: Fonts.body)
            subLabel = l
        }
        let subHeight = subLabel?.frame.height ?? 0
        let height = 64 * s + (subLabel == nil ? 0 : subHeight + 10 * s)
        let panel = Panel(size: CGSize(width: width, height: height), color: Palette.panel, stroke: color)
        node.addChild(panel)
        t.position = CGPoint(x: 0, y: subLabel == nil ? 0 : height / 2 - 30 * s)
        node.addChild(t)
        if let l = subLabel {
            l.position = CGPoint(x: 0, y: t.position.y - 22 * s - subHeight / 2)
            node.addChild(l)
        }
        node.setScale(0.5)
        node.alpha = 0
        node.run(.sequence([
            .group([.fadeIn(withDuration: 0.15), .sequence([.scale(to: 1.08, duration: 0.15), .scale(to: 1, duration: 0.08)])]),
            .wait(forDuration: subtitle == nil ? 1.4 : 2.4),
            .group([.fadeOut(withDuration: 0.3), .moveBy(x: 0, y: 30 * s, duration: 0.3)]),
            .removeFromParent()
        ]))
        return node
    }

    static func toast(_ text: String, in size: CGSize, insets: UIEdgeInsets) -> SKNode {
        let node = SKNode()
        node.zPosition = Z.modal + 10
        let width = Layout.contentWidth(size, max: 380)
        let panel = Panel(size: CGSize(width: width, height: 52 * Layout.scale), color: Palette.panel, stroke: Palette.sun, radius: 20)
        node.addChild(panel)
        let label = SKLabelNode.make(text, size: 15 * Layout.scale, color: Palette.text, font: Fonts.bold)
        node.addChild(label)
        let y = size.height - max(insets.top, 20) - 40 * Layout.scale
        node.position = CGPoint(x: size.width / 2, y: y + 100 * Layout.scale)
        node.run(.sequence([
            .moveTo(y: y, duration: 0.25),
            .wait(forDuration: 2.2),
            .moveTo(y: y + 100 * Layout.scale, duration: 0.25),
            .removeFromParent()
        ]))
        return node
    }
}

// MARK: - Фон меню (мягкое небо с облачками и звёздочками)

final class SoftSky: SKNode {
    private let sky = SKSpriteNode()
    private var drifters: [SKNode] = []
    private var size: CGSize

    init(size: CGSize, top: SKColor, bottom: SKColor) {
        self.size = size
        super.init()
        zPosition = Z.sky
        addChild(sky)
        rebuild(size: size, top: top, bottom: bottom)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func rebuild(size: CGSize, top: SKColor, bottom: SKColor) {
        self.size = size
        sky.texture = TextureFactory.verticalGradient(top: top, bottom: bottom)
        sky.size = size
        sky.position = CGPoint(x: size.width / 2, y: size.height / 2)
        drifters.forEach { $0.removeFromParent() }
        drifters.removeAll()

        let count = Layout.isPad ? 10 : 6
        for i in 0..<count {
            let w = CGFloat.rand(90, 170) * Layout.scale
            let cloud = SKShapeNode(path: Shapes.cloud(width: w, height: w * 0.55))
            cloud.fillColor = SKColor(white: 1, alpha: Theme.isDark ? 0.08 : 0.55)
            cloud.lineWidth = 0
            cloud.position = CGPoint(x: CGFloat.rand(0, size.width),
                                     y: size.height * CGFloat(i + 1) / CGFloat(count + 1))
            cloud.zPosition = 1
            addChild(cloud)
            drifters.append(cloud)
        }
        if Theme.isDark {
            for _ in 0..<(Layout.isPad ? 70 : 40) {
                let star = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 10, height: 10))
                star.setScale(CGFloat.rand(0.5, 1.4))
                star.position = CGPoint(x: CGFloat.rand(0, size.width), y: CGFloat.rand(size.height * 0.3, size.height))
                star.blendMode = .add
                star.alpha = CGFloat.rand(0.3, 0.9)
                star.zPosition = 0.5
                star.run(.repeatForever(.sequence([
                    .fadeAlpha(to: 0.2, duration: Double.rand(0.8, 2)),
                    .fadeAlpha(to: 0.9, duration: Double.rand(0.8, 2))
                ])))
                addChild(star)
                drifters.append(star)
            }
        }
    }

    func update(dt: TimeInterval) {
        for (i, node) in drifters.enumerated() where node is SKShapeNode {
            node.position.x += CGFloat(dt) * CGFloat(8 + i % 4 * 4) * Layout.scale
            if node.position.x > size.width + 120 * Layout.scale {
                node.position.x = -120 * Layout.scale
            }
        }
    }
}
