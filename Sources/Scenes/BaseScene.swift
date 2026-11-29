//
//  BaseScene.swift
//  Общая основа для экранов меню: мягкое небо, смена темы, прокрутка пальцем, кнопка «домой».
//

import SpriteKit
import UIKit

class BaseScene: SKScene {
    var sky: SoftSky!
    let ui = SKNode()

    /// Если задан — этот узел прокручивается вертикально пальцем.
    var scrollContent: SKNode?
    var scrollMinY: CGFloat = 0
    var scrollMaxY: CGFloat = 0

    private var lastTime: TimeInterval = 0
    private var touchStart: CGPoint?
    private var lastTouch: CGPoint?
    private var didScroll = false
    private var scrollVelocity: CGFloat = 0

    var s: CGFloat { Layout.scale }
    var insets: UIEdgeInsets { SafeArea.insets(view) }
    var topY: CGFloat { size.height - max(insets.top, 20) - 40 * s }
    var bottomY: CGFloat { max(insets.bottom, 12) + 20 * s }

    required override init(size: CGSize) {
        super.init(size: size)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    var skyTop: SKColor { Theme.isDark ? SKColor(hex: 0x241B5E) : SKColor(hex: 0xBDE6FF) }
    var skyBottom: SKColor { Theme.isDark ? SKColor(hex: 0x5B3F99) : SKColor(hex: 0xFFF1E0) }

    override func didMove(to view: SKView) {
        Layout.update(for: size)
        backgroundColor = Palette.background
        sky = SoftSky(size: size, top: skyTop, bottom: skyBottom)
        addChild(sky)
        addChild(ui)
        build()
        NotificationCenter.default.addObserver(self, selector: #selector(themeDidChange),
                                               name: Theme.didChange, object: nil)
    }

    override func willMove(from view: SKView) {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func themeDidChange() {
        backgroundColor = Palette.background
        sky.rebuild(size: size, top: skyTop, bottom: skyBottom)
        rebuild()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard view != nil, sky != nil else { return }
        Layout.update(for: size)
        sky.rebuild(size: size, top: skyTop, bottom: skyBottom)
        rebuild()
    }

    /// Полностью перестраивает интерфейс экрана.
    func rebuild() {
        ui.removeAllChildren()
        scrollContent = nil
        build()
    }

    /// Переопределяется в наследниках. Вызывается при показе, смене темы и размера.
    func build() {}

    /// Кадр анимации для наследников.
    func tick(dt: TimeInterval) {}

    /// Нажатие (без прокрутки). По умолчанию — кнопки.
    func handleTap(at point: CGPoint) {
        pressButton(at: point)
    }

    override func update(_ currentTime: TimeInterval) {
        let dt: TimeInterval = lastTime == 0 ? 1.0 / 60.0 : min(currentTime - lastTime, 1.0 / 30.0)
        lastTime = currentTime
        sky?.update(dt: dt)
        if let content = scrollContent, touchStart == nil, abs(scrollVelocity) > 1 {
            content.position.y = (content.position.y + scrollVelocity * CGFloat(dt)).clamped(scrollMinY, scrollMaxY)
            scrollVelocity *= 0.92
        }
        tick(dt: dt)
    }

    // MARK: - Касания

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first else { return }
        let p = t.location(in: self)
        touchStart = p
        lastTouch = p
        didScroll = false
        scrollVelocity = 0
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first, let start = touchStart, let last = lastTouch else { return }
        let p = t.location(in: self)
        if let content = scrollContent {
            if !didScroll && p.distance(to: start) > 10 { didScroll = true }
            if didScroll {
                let dy = p.y - last.y
                content.position.y = (content.position.y + dy).clamped(scrollMinY, scrollMaxY)
                scrollVelocity = dy * 60
            }
        }
        lastTouch = p
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer {
            touchStart = nil
            lastTouch = nil
        }
        guard let t = touches.first, !didScroll else { return }
        handleTap(at: t.location(in: self))
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchStart = nil
        lastTouch = nil
    }

    // MARK: - Общие элементы

    /// Заголовок экрана с кнопкой «домой». Возвращает высоту, ниже которой можно размещать контент.
    @discardableResult
    func addHeader(_ title: String, emoji: String) -> CGFloat {
        let home = IconButton(icon: "🏠", caption: nil, diameter: 52, color: Palette.lavender) { [weak self] in
            self?.goHome()
        }
        home.position = CGPoint(x: insets.left + 44 * s, y: topY)
        home.zPosition = Z.hud
        ui.addChild(home)

        let label = SKLabelNode.make("\(emoji) \(title)", size: 28 * s, color: Palette.text, font: Fonts.title)
        label.position = CGPoint(x: size.width / 2 + 20 * s, y: topY)
        label.zPosition = Z.hud
        ui.addChild(label)
        return topY - 50 * s
    }

    func addWallet(at point: CGPoint) -> SKLabelNode {
        let pill = SKShapeNode(rectOf: CGSize(width: 120 * s, height: 38 * s), cornerRadius: 19 * s)
        pill.fillColor = Palette.panel
        pill.strokeColor = Palette.sun
        pill.lineWidth = 2
        pill.position = point
        pill.zPosition = Z.hud
        ui.addChild(pill)
        let label = SKLabelNode.make("✨ \(Save.shared.lights)", size: 18 * s, color: Palette.text, font: Fonts.title)
        pill.addChild(label)
        return label
    }

    func toast(_ text: String) {
        addChild(Popups.toast(text, in: size, insets: insets))
    }

    func goHome() {
        SceneRouter.go(to: MenuScene(size: size), from: self)
    }

    /// Создаёт прокручиваемую область. contentHeight — полная высота содержимого, visibleTop/Bottom — границы окна.
    func makeScroll(contentHeight: CGFloat, visibleTop: CGFloat, visibleBottom: CGFloat) -> SKNode {
        let crop = SKCropNode()
        let mask = SKSpriteNode(color: .white, size: CGSize(width: size.width, height: visibleTop - visibleBottom))
        mask.position = CGPoint(x: size.width / 2, y: (visibleTop + visibleBottom) / 2)
        crop.maskNode = mask
        ui.addChild(crop)
        let content = SKNode()
        crop.addChild(content)
        let visible = visibleTop - visibleBottom
        scrollMinY = 0
        scrollMaxY = max(0, contentHeight - visible)
        content.position = .zero
        scrollContent = content
        return content
    }
}
