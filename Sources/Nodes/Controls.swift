//
//  Controls.swift
//  Виртуальный джойстик, кнопки действий и основа для открытых режимов
//  (Неон-Сити и Кубоград): камера, HUD на камере, мультитач.
//

import SpriteKit
import UIKit

// MARK: - Джойстик

final class Joystick: SKNode {
    private let base: SKShapeNode
    private let knob: SKShapeNode
    let radius: CGFloat
    private(set) var vector: CGVector = .zero
    var touch: UITouch?
    private var origin: CGPoint = .zero

    override init() {
        radius = 62 * Layout.scale
        base = SKShapeNode(circleOfRadius: radius)
        knob = SKShapeNode(circleOfRadius: 28 * Layout.scale)
        super.init()
        base.fillColor = SKColor(white: 1, alpha: 0.12)
        base.strokeColor = SKColor(white: 1, alpha: 0.4)
        base.lineWidth = 3
        knob.fillColor = SKColor(white: 1, alpha: 0.55)
        knob.strokeColor = .white
        knob.lineWidth = 2
        addChild(base)
        addChild(knob)
        alpha = 0.6
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func begin(at p: CGPoint) {
        origin = p
        position = p
        alpha = 1
        update(to: p)
    }

    func update(to p: CGPoint) {
        var d = p - origin
        let len = d.length
        if len > radius { d = d * (radius / len) }
        knob.position = d
        vector = CGVector(dx: d.x / radius, dy: d.y / radius)
    }

    func end(rest: CGPoint) {
        touch = nil
        vector = .zero
        knob.position = .zero
        position = rest
        alpha = 0.6
    }

    var magnitude: CGFloat { sqrt(vector.dx * vector.dx + vector.dy * vector.dy) }
}

// MARK: - Кнопка действия (поддерживает удержание)

final class ActionButton: SKNode {
    private let circle: SKShapeNode
    private let icon: SKLabelNode
    private let caption: SKLabelNode?
    let radius: CGFloat
    var onPress: (() -> Void)?
    var onRelease: (() -> Void)?
    var touch: UITouch?
    private(set) var isHeld = false

    init(icon text: String, caption captionText: String? = nil, diameter: CGFloat = 70, color: SKColor) {
        radius = diameter * Layout.scale / 2
        circle = SKShapeNode(circleOfRadius: radius)
        circle.fillColor = color.withAlpha(0.55)
        circle.strokeColor = color.mixed(with: .white, 0.5)
        circle.lineWidth = 3
        icon = SKLabelNode.emoji(text, size: radius * 0.95)
        if let c = captionText {
            let l = SKLabelNode.make(c, size: 11 * Layout.scale, color: .white, font: Fonts.main)
            l.position = CGPoint(x: 0, y: -radius - 10 * Layout.scale)
            caption = l
        } else {
            caption = nil
        }
        super.init()
        addChild(circle)
        addChild(icon)
        if let c = caption { addChild(c) }
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setIcon(_ text: String) { icon.text = text }
    func setCaption(_ text: String) { caption?.text = text }

    func setColor(_ color: SKColor) {
        circle.fillColor = color.withAlpha(0.55)
        circle.strokeColor = color.mixed(with: .white, 0.5)
    }

    func hitTest(_ p: CGPoint, in cameraSpace: Bool = true) -> Bool {
        !isHidden && p.distance(to: position) < radius * 1.25
    }

    func press() {
        isHeld = true
        setScale(0.9)
        Haptics.tap()
        onPress?()
    }

    func release() {
        isHeld = false
        touch = nil
        setScale(1)
        onRelease?()
    }
}

// MARK: - Основа для открытых режимов

class ModeScene: SKScene {
    let cam = SKCameraNode()
    let hud = SKNode()
    let joystick = Joystick()
    var actionButtons: [ActionButton] = []
    var s: CGFloat { Layout.scale }
    var insets: UIEdgeInsets { SafeArea.insets(view) }
    private var lastTime: TimeInterval = 0
    private var homeButton: ActionButton!
    private var modal: SKNode?

    /// Левая половина экрана — джойстик, остальное — касания мира.
    var joystickRest: CGPoint {
        CGPoint(x: -size.width / 2 + insets.left + 100 * s, y: -size.height / 2 + max(insets.bottom, 10) + 100 * s)
    }

    override func didMove(to view: SKView) {
        Layout.update(for: size)
        view.isMultipleTouchEnabled = true
        addChild(cam)
        camera = cam
        hud.zPosition = Z.hud
        cam.addChild(hud)
        joystick.position = joystickRest
        hud.addChild(joystick)
        homeButton = ActionButton(icon: "🏠", diameter: 50, color: Palette.lavender)
        homeButton.position = CGPoint(x: -size.width / 2 + insets.left + 40 * s, y: size.height / 2 - max(insets.top, 16) - 34 * s)
        homeButton.onPress = { [weak self] in self?.goHome() }
        addAction(homeButton)
        setup()
    }

    override func willMove(from view: SKView) {
        view.isMultipleTouchEnabled = false
        persist()
        NotificationCenter.default.removeObserver(self)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard view != nil, homeButton != nil else { return }
        Layout.update(for: size)
        joystick.position = joystickRest
        homeButton.position = CGPoint(x: -size.width / 2 + insets.left + 40 * s, y: size.height / 2 - max(insets.top, 16) - 34 * s)
        layoutHUD()
    }

    func addAction(_ b: ActionButton) {
        hud.addChild(b)
        actionButtons.append(b)
    }

    // MARK: Для наследников

    func setup() {}
    func layoutHUD() {}
    func tick(dt: TimeInterval) {}
    func worldTap(at worldPoint: CGPoint) {}
    func persist() {}

    func goHome() {
        persist()
        SceneRouter.go(to: MenuScene(size: size), from: self)
    }

    // MARK: Модальные окна

    var isModalShown: Bool { modal != nil }

    func showModal(title: String, lines: [String], buttons: [(String, SKColor, () -> Void)]) {
        closeModal()
        let node = SKNode()
        node.zPosition = Z.modal
        let dim = SKSpriteNode(color: SKColor(white: 0, alpha: 0.6), size: size)
        node.addChild(dim)
        let width = Layout.contentWidth(size, max: 420)
        let height = (120 + CGFloat(lines.count) * 26 + CGFloat(buttons.count) * 62) * s
        let panel = Panel(size: CGSize(width: width, height: height), color: Palette.panel, stroke: Palette.sun)
        node.addChild(panel)
        var y = height / 2 - 40 * s
        let t = SKLabelNode.make(title, size: 24 * s, color: Palette.sun, font: Fonts.main)
        t.position = CGPoint(x: 0, y: y)
        panel.addChild(t)
        y -= 40 * s
        for line in lines {
            let l = SKLabelNode.paragraph(line, size: 15 * s, width: width - 40 * s, color: Palette.text, font: Fonts.main)
            l.position = CGPoint(x: 0, y: y)
            panel.addChild(l)
            y -= 26 * s
        }
        y -= 16 * s
        for b in buttons {
            let action = b.2
            let button = Button(b.0, width: 260, height: 52, color: b.1, fontSize: 18) { [weak self] in
                self?.closeModal()
                action()
            }
            button.position = CGPoint(x: 0, y: y)
            panel.addChild(button)
            y -= 62 * s
        }
        panel.popIn()
        hud.addChild(node)
        modal = node
    }

    func closeModal() {
        modal?.removeFromParent()
        modal = nil
    }

    func banner(_ title: String, sub: String? = nil, emoji: String? = nil, color: SKColor = Palette.sun) {
        let b = Popups.banner(title, subtitle: sub, emoji: emoji, in: size, color: color)
        b.position = CGPoint(x: 0, y: size.height * 0.15)
        hud.addChild(b)
    }

    func toast(_ text: String) {
        let t = Popups.toast(text, in: size, insets: insets)
        t.position.x -= size.width / 2
        t.position.y -= size.height / 2
        t.removeAllActions()
        let y = size.height / 2 - max(insets.top, 20) - 90 * s
        t.position.y = y + 120 * s
        t.run(.sequence([.moveTo(y: y, duration: 0.25), .wait(forDuration: 2.2), .moveTo(y: y + 120 * s, duration: 0.25), .removeFromParent()]))
        hud.addChild(t)
    }

    // MARK: Цикл

    override func update(_ currentTime: TimeInterval) {
        let dt: TimeInterval = lastTime == 0 ? 1.0 / 60.0 : min(currentTime - lastTime, 1.0 / 30.0)
        lastTime = currentTime
        if modal == nil { tick(dt: dt) }
    }

    // MARK: Мультитач

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            let hudPoint = t.location(in: cam)
            if let m = modal {
                pressButton(at: t.location(in: self), inside: m)
                continue
            }
            if let b = actionButtons.first(where: { $0.touch == nil && $0.hitTest(hudPoint) }) {
                b.touch = t
                b.press()
                continue
            }
            if joystick.touch == nil && hudPoint.x < 0 && hudPoint.y < size.height * 0.2 {
                joystick.touch = t
                joystick.begin(at: hudPoint)
                continue
            }
            worldTap(at: t.location(in: self))
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches where t == joystick.touch {
            joystick.update(to: t.location(in: cam))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        endTouches(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        endTouches(touches)
    }

    private func endTouches(_ touches: Set<UITouch>) {
        for t in touches {
            if t == joystick.touch { joystick.end(rest: joystickRest) }
            for b in actionButtons where b.touch == t { b.release() }
        }
    }
}
