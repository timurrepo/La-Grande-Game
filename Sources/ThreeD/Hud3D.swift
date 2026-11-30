//
//  Hud3D.swift
//  Интерфейс поверх 3D: джойстик, кнопки действий, мини-карта, статусы,
//  баннеры, реплики NPC и модальные окна. Касания приходят из UIView вручную.
//

import SpriteKit
import SceneKit
import UIKit

final class Hud3D: SKScene {
    let joystick = Joystick()
    private(set) var buttons: [ActionButton] = []
    let moneyLabel = SKLabelNode.make("", size: 17, color: .white, font: Fonts.main)
    let districtLabel = SKLabelNode.make("", size: 20, color: .white, font: Fonts.main)
    let clockLabel = SKLabelNode.make("", size: 15, color: .white, font: Fonts.main)
    let questLabel = SKLabelNode.make("", size: 15, color: SKColor(hex: 0x7DF2C8), font: Fonts.main)
    let wantedLabel = SKLabelNode.make("", size: 24, color: SKColor(hex: 0xFFD23C), font: Fonts.main)
    let speech = SKNode()
    private let speechLabel = SKLabelNode.make("", size: 15, color: .white, font: Fonts.main)
    private let speechBG = SKShapeNode()
    let minimap = SKNode()
    let mapPlayer = SKShapeNode(circleOfRadius: 4)
    let mapTarget = SKShapeNode(circleOfRadius: 4)
    let mapEvent = SKShapeNode(circleOfRadius: 5)
    var mapPolice: [SKShapeNode] = []
    let arrow = SKShapeNode()
    private(set) var modal: SKNode?
    var insets: UIEdgeInsets = .zero
    var s: CGFloat { Layout.scale }
    var mapSide: CGFloat { 120 * Layout.scale }

    override init(size: CGSize) {
        super.init(size: size)
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        scaleMode = .resizeFill
        backgroundColor = .clear
        addChild(joystick)
        for l in [moneyLabel, districtLabel, clockLabel, questLabel, wantedLabel] {
            l.horizontalAlignmentMode = .left
            addChild(l)
        }
        districtLabel.horizontalAlignmentMode = .center
        wantedLabel.horizontalAlignmentMode = .center
        questLabel.horizontalAlignmentMode = .center

        speechBG.fillColor = SKColor(white: 0, alpha: 0.65)
        speechBG.strokeColor = SKColor(white: 1, alpha: 0.4)
        speech.addChild(speechBG)
        speech.addChild(speechLabel)
        speech.alpha = 0
        addChild(speech)

        let bg = SKShapeNode(rectOf: CGSize(width: mapSide, height: mapSide), cornerRadius: 12)
        bg.fillColor = SKColor(white: 0, alpha: 0.55)
        bg.strokeColor = SKColor(white: 1, alpha: 0.5)
        minimap.addChild(bg)
        mapPlayer.fillColor = SKColor(hex: 0xFFD23C)
        mapPlayer.strokeColor = .white
        mapPlayer.zPosition = 3
        mapTarget.fillColor = SKColor(hex: 0xFF3B6B)
        mapTarget.strokeColor = .white
        mapTarget.zPosition = 2
        mapEvent.fillColor = SKColor(hex: 0x8A5CFF)
        mapEvent.strokeColor = .white
        mapEvent.zPosition = 2
        minimap.addChild(mapPlayer)
        minimap.addChild(mapTarget)
        minimap.addChild(mapEvent)
        addChild(minimap)

        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0, y: 18))
        p.addLine(to: CGPoint(x: -11, y: -8))
        p.addLine(to: CGPoint(x: 11, y: -8))
        p.closeSubpath()
        arrow.path = p
        arrow.fillColor = SKColor(hex: 0xFF3B6B)
        arrow.strokeColor = .white
        arrow.lineWidth = 2
        arrow.isHidden = true
        addChild(arrow)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func addButton(_ b: ActionButton) {
        addChild(b)
        buttons.append(b)
    }

    var joystickRest: CGPoint {
        CGPoint(x: -size.width / 2 + insets.left + 100 * s, y: -size.height / 2 + max(insets.bottom, 10) + 100 * s)
    }

    /// Рисует дороги на мини-карте.
    func drawRoads(count: Int, center: (Int) -> Float, mapSize: Float) {
        let k = mapSide / CGFloat(mapSize)
        for i in 0...count {
            let c = CGFloat(center(i)) * k - mapSide / 2
            let v = SKSpriteNode(color: SKColor(white: 1, alpha: 0.3), size: CGSize(width: 2, height: mapSide))
            v.position = CGPoint(x: c, y: 0)
            minimap.addChild(v)
            let h = SKSpriteNode(color: SKColor(white: 1, alpha: 0.3), size: CGSize(width: mapSide, height: 2))
            h.position = CGPoint(x: 0, y: c)
            minimap.addChild(h)
        }
    }

    func mapPoint(x: Float, z: Float, mapSize: Float) -> CGPoint {
        let k = mapSide / CGFloat(mapSize)
        return CGPoint(x: CGFloat(x) * k - mapSide / 2, y: mapSide / 2 - CGFloat(z) * k)
    }

    func layout() {
        let w = size.width / 2
        let h = size.height / 2
        let top = h - max(insets.top, 16) - 30 * s
        joystick.position = joystickRest
        moneyLabel.position = CGPoint(x: -w + insets.left + 90 * s, y: top)
        districtLabel.position = CGPoint(x: 0, y: top)
        clockLabel.position = CGPoint(x: -w + insets.left + 90 * s, y: top - 26 * s)
        wantedLabel.position = CGPoint(x: 0, y: top - 30 * s)
        questLabel.position = CGPoint(x: 0, y: top - 56 * s)
        minimap.position = CGPoint(x: w - insets.right - mapSide / 2 - 12 * s, y: top - mapSide / 2 + 14 * s)
        speech.position = CGPoint(x: 0, y: -h + max(insets.bottom, 10) + 230 * s)
        arrow.position = CGPoint(x: 0, y: h * 0.35)
    }

    // MARK: Реплики и баннеры

    func say(_ text: String) {
        speechLabel.text = text
        speechLabel.fontSize = 15 * s
        if speechLabel.frame.width > size.width - 40 { speechLabel.setScale((size.width - 40) / speechLabel.frame.width) } else { speechLabel.setScale(1) }
        let w = min(size.width - 20, speechLabel.frame.width + 30)
        speechBG.path = CGPath(roundedRect: CGRect(x: -w / 2, y: -20 * s, width: w, height: 40 * s), cornerWidth: 14, cornerHeight: 14, transform: nil)
        speech.removeAllActions()
        speech.alpha = 1
        speech.run(.sequence([.wait(forDuration: 3.5), .fadeOut(withDuration: 0.4)]))
    }

    func banner(_ title: String, sub: String? = nil, emoji: String? = nil, color: SKColor = SKColor(hex: 0xFFD23C)) {
        let b = Popups.banner(title, subtitle: sub, emoji: emoji, in: size, color: color)
        b.position = CGPoint(x: 0, y: size.height * 0.12)
        addChild(b)
    }

    func toast(_ text: String) {
        let node = SKNode()
        let width = min(size.width - 40, 420 * s)
        let panel = Panel(size: CGSize(width: width, height: 46 * s), color: SKColor(white: 0, alpha: 0.7), stroke: SKColor(hex: 0x8A5CFF), radius: 16)
        node.addChild(panel)
        let l = SKLabelNode.make(text, size: 14 * s, color: .white, font: Fonts.main)
        if l.frame.width > width - 20 { l.setScale((width - 20) / l.frame.width) }
        node.addChild(l)
        let y = size.height / 2 - max(insets.top, 16) - 120 * s
        node.position = CGPoint(x: 0, y: y + 200)
        node.run(.sequence([.moveTo(y: y, duration: 0.25), .wait(forDuration: 2.6), .fadeOut(withDuration: 0.3), .removeFromParent()]))
        addChild(node)
    }

    // MARK: Модальные окна

    func showModal(title: String, lines: [String], buttons list: [(String, SKColor, () -> Void)]) {
        closeModal()
        let node = SKNode()
        node.zPosition = 500
        let dim = SKSpriteNode(color: SKColor(white: 0, alpha: 0.55), size: CGSize(width: size.width * 2, height: size.height * 2))
        node.addChild(dim)
        let width = min(size.width - 30, 440 * s)
        var textHeight: CGFloat = 0
        var labels: [SKLabelNode] = []
        for line in lines {
            let l = SKLabelNode.paragraph(line, size: 15 * s, width: width - 40 * s, color: .white, font: Fonts.main)
            labels.append(l)
            textHeight += l.frame.height + 10 * s
        }
        let height = 90 * s + textHeight + CGFloat(list.count) * 60 * s
        let panel = Panel(size: CGSize(width: width, height: height), color: SKColor(hex: 0x15122E, alpha: 0.96), stroke: SKColor(hex: 0x8A5CFF))
        node.addChild(panel)
        var y = height / 2 - 34 * s
        let t = SKLabelNode.make(title, size: 21 * s, color: SKColor(hex: 0xFFD23C), font: Fonts.main)
        if t.frame.width > width - 30 { t.setScale((width - 30) / t.frame.width) }
        t.position = CGPoint(x: 0, y: y)
        panel.addChild(t)
        y -= 30 * s
        for l in labels {
            y -= l.frame.height / 2
            l.position = CGPoint(x: 0, y: y)
            panel.addChild(l)
            y -= l.frame.height / 2 + 10 * s
        }
        y -= 22 * s
        for item in list {
            let action = item.2
            let b = Button(item.0, width: min(300, width / s - 30), height: 50, color: item.1, fontSize: 17) { [weak self] in
                self?.closeModal()
                action()
            }
            b.position = CGPoint(x: 0, y: y)
            panel.addChild(b)
            y -= 60 * s
        }
        panel.popIn()
        addChild(node)
        modal = node
    }

    func closeModal() {
        modal?.removeFromParent()
        modal = nil
    }

    /// Обработка нажатия в модальном окне. true — касание поглощено.
    func handleModalTap(_ p: CGPoint) -> Bool {
        guard let m = modal else { return false }
        pressButton(at: p, inside: m)
        return true
    }
}

/// SCNView, который передаёт касания контроллеру.
final class TouchSCNView: SCNView {
    weak var touchDelegate: TouchRouting?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { touchDelegate?.began(touches) }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { touchDelegate?.moved(touches) }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { touchDelegate?.ended(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { touchDelegate?.ended(touches) }
}

protocol TouchRouting: AnyObject {
    func began(_ touches: Set<UITouch>)
    func moved(_ touches: Set<UITouch>)
    func ended(_ touches: Set<UITouch>)
}

