//
//  Creator3D.swift
//  CREATIVE MODE 2.0 — свободное 3D-строительство из деталей, свои модели (префабы),
//  редактор уровней, свои правила игры, тест-режим и турнир для нескольких игроков
//  на одном устройстве. Плюс редактор персонажа.
//

import SceneKit
import SpriteKit
import UIKit

// MARK: - Данные

enum PieceKind: String, Codable, CaseIterable {
    case block, half, ramp, pillar, ball, glass, coin, checkpoint, finish, spawn, lava, bounce, tree, lamp, npc

    var icon: String {
        switch self {
        case .block: return "🟫"
        case .half: return "▬"
        case .ramp: return "📐"
        case .pillar: return "🏛"
        case .ball: return "⚪️"
        case .glass: return "🔷"
        case .coin: return "💰"
        case .checkpoint: return "🚩"
        case .finish: return "🏁"
        case .spawn: return "🧍"
        case .lava: return "🔥"
        case .bounce: return "🟢"
        case .tree: return "🌳"
        case .lamp: return "💡"
        case .npc: return "🙂"
        }
    }

    var title: String {
        switch self {
        case .block: return "Блок"
        case .half: return "Плита"
        case .ramp: return "Ступень"
        case .pillar: return "Колонна"
        case .ball: return "Шар"
        case .glass: return "Стекло"
        case .coin: return "Монета"
        case .checkpoint: return "Чекпоинт"
        case .finish: return "Финиш"
        case .spawn: return "Старт"
        case .lava: return "Лава"
        case .bounce: return "Батут"
        case .tree: return "Дерево"
        case .lamp: return "Фонарь"
        case .npc: return "Житель"
        }
    }

    /// Твёрдая ли деталь (по ней можно ходить).
    var isSolid: Bool {
        switch self {
        case .coin, .checkpoint, .finish, .spawn, .npc: return false
        default: return true
        }
    }
}

struct Piece: Codable {
    var kind: PieceKind
    var x: Int
    var y: Int
    var z: Int
    var rot: Int
    var color: Int
}

struct GameRules: Codable {
    enum Goal: Int, Codable, CaseIterable {
        case reachFinish, collectAll, survive, freeBuild
        var title: String {
            switch self {
            case .reachFinish: return "Добежать до финиша"
            case .collectAll: return "Собрать все монеты"
            case .survive: return "Продержаться до конца таймера"
            case .freeBuild: return "Свободная прогулка"
            }
        }
    }
    var goal: Goal = .reachFinish
    var timeLimit: Int = 90
    var lives: Int = 3
    var gravity: Int = 1
    var speed: Int = 1
    var jump: Int = 1
    var players: Int = 1
}

struct LevelDoc: Codable {
    var id: String
    var name: String
    var pieces: [Piece]
    var rules: GameRules
    var sky: Int
}

struct Prefab: Codable {
    var name: String
    var pieces: [Piece]
}

enum CreatorStore {
    private static let levelsKey = "lumi3.levels"
    private static let prefabsKey = "lumi3.prefabs"

    static var levels: [LevelDoc] {
        get {
            guard let d = UserDefaults.standard.data(forKey: levelsKey),
                  let list = try? JSONDecoder().decode([LevelDoc].self, from: d), !list.isEmpty else { return [demoLevel()] }
            return list
        }
        set { if let d = try? JSONEncoder().encode(newValue) { UserDefaults.standard.set(d, forKey: levelsKey) } }
    }

    static var prefabs: [Prefab] {
        get {
            guard let d = UserDefaults.standard.data(forKey: prefabsKey),
                  let list = try? JSONDecoder().decode([Prefab].self, from: d) else { return [] }
            return list
        }
        set { if let d = try? JSONEncoder().encode(newValue) { UserDefaults.standard.set(d, forKey: prefabsKey) } }
    }

    static func save(_ level: LevelDoc) {
        var list = levels
        if let i = list.firstIndex(where: { $0.id == level.id }) { list[i] = level } else { list.append(level) }
        levels = list
    }

    static func delete(_ id: String) {
        levels = levels.filter { $0.id != id }
    }

    static func newLevel() -> LevelDoc {
        var pieces: [Piece] = []
        for x in -3...3 { for z in -3...3 { pieces.append(Piece(kind: .block, x: x, y: 0, z: z, rot: 0, color: 3)) } }
        pieces.append(Piece(kind: .spawn, x: 0, y: 1, z: 0, rot: 0, color: 0))
        return LevelDoc(id: UUID().uuidString, name: "Уровень \(levels.count + 1)", pieces: pieces, rules: GameRules(), sky: 0)
    }

    static func demoLevel() -> LevelDoc {
        var p: [Piece] = []
        for x in -2...2 { for z in -2...2 { p.append(Piece(kind: .block, x: x, y: 0, z: z, rot: 0, color: 3)) } }
        p.append(Piece(kind: .spawn, x: 0, y: 1, z: 0, rot: 0, color: 0))
        var x = 0, y = 1, z = 4
        for i in 0..<14 {
            p.append(Piece(kind: i % 4 == 3 ? .bounce : .block, x: x, y: y, z: z, rot: 0, color: i % 8))
            p.append(Piece(kind: .coin, x: x, y: y + 1, z: z, rot: 0, color: 0))
            if i % 3 == 2 { y += 1 }
            if i % 2 == 0 { z += 2 } else { x += 2 }
            if i == 7 { p.append(Piece(kind: .checkpoint, x: x, y: y + 1, z: z, rot: 0, color: 0)) }
        }
        for lx in -6...12 { p.append(Piece(kind: .lava, x: lx, y: -2, z: 10, rot: 0, color: 0)) }
        p.append(Piece(kind: .block, x: x, y: y, z: z + 2, rot: 0, color: 5))
        p.append(Piece(kind: .finish, x: x, y: y + 1, z: z + 2, rot: 0, color: 0))
        return LevelDoc(id: "demo", name: "Демо: Небесный паркур", pieces: p, rules: GameRules(), sky: 1)
    }
}

enum CreatorPalette {
    static let colors: [UInt32] = [0xF4F4F4, 0xD8344A, 0xFF7A2E, 0x6BC46A, 0x3A8CFF, 0x8A5CFF, 0xF4C430, 0x2A2A33, 0xA87A40, 0xFF5FA8]
}

// MARK: - Сборка 3D-узла детали

enum PieceBuilder {
    static func node(for p: Piece) -> SCNNode {
        let color = CreatorPalette.colors[p.color % CreatorPalette.colors.count]
        let m = Mat.color(color, rough: 0.6)
        let n: SCNNode
        switch p.kind {
        case .block: n = Parts.box(1, 1, 1, m, chamfer: 0.04)
        case .half:
            n = Parts.box(1, 0.3, 1, m, chamfer: 0.03)
            n.pivot = SCNMatrix4MakeTranslation(0, 0.35, 0)
        case .ramp:
            let step = SCNNode()
            let low = Parts.box(1, 0.5, 1, m, chamfer: 0.03)
            low.position = SCNVector3(0, -0.25, 0)
            step.addChildNode(low)
            let high = Parts.box(1, 0.5, 0.5, m, chamfer: 0.03)
            high.position = SCNVector3(0, 0.25, -0.25)
            step.addChildNode(high)
            n = step
        case .pillar: n = Parts.cyl(0.4, 1, m)
        case .ball: n = Parts.sphere(0.5, m)
        case .glass:
            let g = Mat.color(0xBFE6FF, rough: 0.05, metal: 0.2)
            g.transparency = 0.45
            n = Parts.box(1, 1, 1, g)
        case .coin:
            n = Parts.cyl(0.3, 0.08, Mat.color(0xFFD23C, rough: 0.2, metal: 1))
            n.eulerAngles.x = .pi / 2
            let holder = SCNNode()
            holder.addChildNode(n)
            holder.runAction(.repeatForever(.rotateBy(x: 0, y: 3, z: 0, duration: 1.5)))
            holder.name = "coin"
            return finish(holder, p)
        case .checkpoint:
            let flag = SCNNode()
            let pole = Parts.cyl(0.04, 1.4, Mat.color(0xDDDDDD))
            pole.position = SCNVector3(0, 0.2, 0)
            flag.addChildNode(pole)
            let cloth = Parts.box(0.5, 0.3, 0.02, Mat.glow(0x2EAA6A))
            cloth.position = SCNVector3(0.27, 0.75, 0)
            flag.addChildNode(cloth)
            n = flag
        case .finish:
            let arch = SCNNode()
            for side in [-1.0, 1.0] as [Float] {
                let post = Parts.box(0.15, 1.6, 0.15, Mat.color(0x1A1A1E))
                post.position = SCNVector3(side * 0.6, 0.3, 0)
                arch.addChildNode(post)
            }
            let top = Parts.box(1.4, 0.3, 0.15, Mat.glow(0xFFD23C))
            top.position = SCNVector3(0, 1.1, 0)
            arch.addChildNode(top)
            n = arch
        case .spawn:
            let pad = Parts.cyl(0.45, 0.06, Mat.glow(0x4FF0FF))
            pad.position = SCNVector3(0, -0.47, 0)
            n = SCNNode()
            n.addChildNode(pad)
        case .lava:
            n = Parts.box(1, 1, 1, Mat.glow(0xFF4A1A))
        case .bounce:
            let base = SCNNode()
            let b = Parts.box(1, 0.8, 1, Mat.color(0x1A1A1E))
            b.position = SCNVector3(0, -0.1, 0)
            base.addChildNode(b)
            let top = Parts.box(0.9, 0.1, 0.9, Mat.glow(0x2EFF8A))
            top.position = SCNVector3(0, 0.35, 0)
            base.addChildNode(top)
            n = base
        case .tree:
            n = Parts.tree(seed: p.x &+ p.z)
            n.scale = SCNVector3(0.35, 0.35, 0.35)
            n.position = SCNVector3(0, -0.5, 0)
            let holder = SCNNode()
            holder.addChildNode(n)
            return finish(holder, p)
        case .lamp:
            let lamp = Parts.streetLamp(glow: Mat.glow(0xFFE6A8))
            lamp.scale = SCNVector3(0.35, 0.35, 0.35)
            lamp.position = SCNVector3(0, -0.5, 0)
            n = SCNNode()
            n.addChildNode(lamp)
        case .npc:
            let c = Character3D(look: CharacterLook.random(seed: p.x &* 31 &+ p.z))
            c.node.scale = SCNVector3(0.6, 0.6, 0.6)
            c.node.position = SCNVector3(0, -0.5, 0)
            n = SCNNode()
            n.addChildNode(c.node)
        }
        return finish(n, p)
    }

    private static func finish(_ n: SCNNode, _ p: Piece) -> SCNNode {
        let holder = SCNNode()
        holder.addChildNode(n)
        holder.position = SCNVector3(Float(p.x), Float(p.y) + 0.5, Float(p.z))
        holder.eulerAngles.y = Float(p.rot) * .pi / 2
        return holder
    }
}

// MARK: - Интерфейс редактора

final class CreatorHud: SKScene {
    let joystick = Joystick()
    var buttons: [ActionButton] = []
    let titleLabel = SKLabelNode.make("", size: 17, color: .white, font: Fonts.main)
    let infoLabel = SKLabelNode.make("", size: 14, color: SKColor(hex: 0x7DF2C8), font: Fonts.main)
    let palette = SKNode()
    let colorRow = SKNode()
    private(set) var modal: SKNode?
    var insets: UIEdgeInsets = .zero

    override init(size: CGSize) {
        super.init(size: size)
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = .clear
        addChild(joystick)
        addChild(titleLabel)
        addChild(infoLabel)
        addChild(palette)
        addChild(colorRow)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func add(_ b: ActionButton) {
        addChild(b)
        buttons.append(b)
    }

    var joystickRest: CGPoint {
        CGPoint(x: -size.width / 2 + insets.left + 100 * Layout.scale, y: -size.height / 2 + max(insets.bottom, 10) + 100 * Layout.scale)
    }

    func showModal(title: String, lines: [String], buttons list: [(String, SKColor, () -> Void)]) {
        closeModal()
        let s = Layout.scale
        let node = SKNode()
        node.zPosition = 500
        node.addChild(SKSpriteNode(color: SKColor(white: 0, alpha: 0.55), size: CGSize(width: size.width * 2, height: size.height * 2)))
        let width = min(size.width - 30, 440 * s)
        let height = (90 + CGFloat(lines.count) * 26 + CGFloat(list.count) * 56) * s
        let panel = Panel(size: CGSize(width: width, height: min(height, size.height - 40)), color: SKColor(hex: 0x15122E, alpha: 0.96), stroke: SKColor(hex: 0x4FF0FF))
        node.addChild(panel)
        var y = min(height, size.height - 40) / 2 - 32 * s
        let t = SKLabelNode.make(title, size: 20 * s, color: SKColor(hex: 0xFFD23C), font: Fonts.main)
        t.position = CGPoint(x: 0, y: y)
        panel.addChild(t)
        y -= 32 * s
        for line in lines {
            let l = SKLabelNode.make(line, size: 14 * s, color: .white, font: Fonts.main)
            if l.frame.width > width - 30 { l.setScale((width - 30) / l.frame.width) }
            l.position = CGPoint(x: 0, y: y)
            panel.addChild(l)
            y -= 26 * s
        }
        y -= 16 * s
        for item in list {
            let action = item.2
            let b = Button(item.0, width: min(320, width / s - 30), height: 46, color: item.1, fontSize: 15) { [weak self] in
                self?.closeModal()
                action()
            }
            b.position = CGPoint(x: 0, y: y)
            panel.addChild(b)
            y -= 56 * s
        }
        panel.popIn()
        addChild(node)
        modal = node
    }

    func closeModal() {
        modal?.removeFromParent()
        modal = nil
    }

    func toast(_ text: String) {
        let l = SKLabelNode.make(text, size: 15 * Layout.scale, color: .white, font: Fonts.main)
        let bg = SKShapeNode(rectOf: CGSize(width: l.frame.width + 30, height: 36 * Layout.scale), cornerRadius: 14)
        bg.fillColor = SKColor(white: 0, alpha: 0.7)
        bg.strokeColor = SKColor(hex: 0x4FF0FF)
        let node = SKNode()
        node.addChild(bg)
        node.addChild(l)
        node.position = CGPoint(x: 0, y: size.height * 0.22)
        node.run(.sequence([.wait(forDuration: 2.2), .fadeOut(withDuration: 0.3), .removeFromParent()]))
        addChild(node)
    }
}

// MARK: - Редактор и игра

final class CreatorViewController: UIViewController, TouchRouting {
    private enum Mode { case build, erase, paint, play }
    private enum Tool { case piece(PieceKind), prefab(Int) }

    private var scnView: TouchSCNView!
    private let scene = SCNScene()
    private var hud: CreatorHud!
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private let levelRoot = SCNNode()
    private let camNode = SCNNode()
    private let grid = SCNNode()

    private var level: LevelDoc = CreatorStore.levels.first ?? CreatorStore.newLevel()
    private var nodes: [SCNNode] = []
    private var mode: Mode = .build
    private var tool: Tool = .piece(.block)
    private var color = 1
    private var rotation = 0
    private var paletteIndex = 0

    // Камера редактора
    private var orbitYaw: Float = 0.7
    private var orbitPitch: Float = 0.7
    private var orbitDist: Float = 22
    private var orbitCenter = SCNVector3(0, 0, 0)
    private var camTouch: UITouch?
    private var camLast: CGPoint = .zero
    private var camStart: CGPoint = .zero
    private var pinchTouches: [UITouch] = []
    private var lastPinch: CGFloat = 0

    // Игра
    private var player: Character3D?
    private var pos = SCNVector3Zero
    private var vel = SCNVector3Zero
    private var yaw: Float = 0
    private var onGround = false
    private var respawnPoint = SCNVector3Zero
    private var lives = 3
    private var timer: Float = 0
    private var coinsLeft = 0
    private var coinsTotal = 0
    private var solid = Set<String>()
    private var lava = Set<String>()
    private var bounce = Set<String>()
    private var currentPlayer = 1
    private var scores: [(Int, Float, Int)] = []
    private var finished = false
    private var buttonsByName: [String: ActionButton] = [:]

    override func loadView() {
        let v = TouchSCNView(frame: UIScreen.main.bounds)
        v.touchDelegate = self
        v.isMultipleTouchEnabled = true
        v.antialiasingMode = .multisampling2X
        v.backgroundColor = .black
        scnView = v
        view = v
    }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .all }

    override func viewDidLoad() {
        super.viewDidLoad()
        SoundEngine.shared.start()
        SoundEngine.shared.playMusic(.creator)
        Layout.update(for: view.bounds.size)
        scnView.scene = scene
        setupScene()
        setupHud()
        rebuildLevel()
        link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link?.add(to: .main, forMode: .common)
        hud.toast("Нажимай на сетку — ставь детали. Тяни пальцем — вращай камеру")
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard hud != nil else { return }
        Layout.update(for: view.bounds.size)
        hud.size = view.bounds.size
        if #available(iOS 11.0, *) { hud.insets = view.safeAreaInsets }
        layoutHud()
    }

    private func setupScene() {
        scene.rootNode.addChildNode(levelRoot)
        scene.background.contents = Sky.gradient(UIColor(rgb: 0x3A2E6B), UIColor(rgb: 0xFF9AC8))
        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 1200
        sun.light?.castsShadow = true
        sun.eulerAngles = SCNVector3(-1.0, 0.6, 0)
        scene.rootNode.addChildNode(sun)
        let amb = SCNNode()
        amb.light = SCNLight()
        amb.light?.type = .ambient
        amb.light?.intensity = 500
        scene.rootNode.addChildNode(amb)
        let cam = SCNCamera()
        cam.zFar = 400
        camNode.camera = cam
        scene.rootNode.addChildNode(camNode)
        scnView.pointOfView = camNode

        let floor = Parts.box(64, 0.02, 64, Mat.groundTexture(0x1A1A2E, noise: 0x22223A, lines: true))
        floor.geometry?.firstMaterial?.diffuse.contentsTransform = SCNMatrix4MakeScale(64, 64, 1)
        floor.position = SCNVector3(0.5, -0.51, 0.5)
        floor.name = "ground"
        grid.addChildNode(floor)
        scene.rootNode.addChildNode(grid)
    }

    // MARK: HUD

    private func setupHud() {
        hud = CreatorHud(size: view.bounds.size)
        scnView.overlaySKScene = hud
        let specs: [(String, String, String, UInt32)] = [
            ("back", "⬅️", "Выход", 0x555566), ("levels", "📂", "Уровни", 0x3A8CFF), ("rules", "📜", "Правила", 0x8A5CFF),
            ("play", "▶️", "Играть", 0x2EAA6A), ("mode", "🔨", "Строю", 0xFF7A2E), ("rotate", "🔄", "Поворот", 0x6B4A2B),
            ("model", "🧩", "В модель", 0xFF5FA8), ("save", "💾", "Сохранить", 0x2E6BFF), ("jump", "⬆️", "Прыжок", 0x3A8CFF),
            ("stop", "⏹", "Стоп", 0xD8344A), ("char", "🧑", "Персонаж", 0xFF5FA8)
        ]
        for spec in specs {
            let b = ActionButton(icon: spec.1, caption: spec.2, diameter: spec.0 == "jump" ? 80 : 52, color: SKColor(hex: spec.3))
            hud.add(b)
            buttonsByName[spec.0] = b
        }
        buttonsByName["back"]?.onPress = { [weak self] in self?.exit() }
        buttonsByName["levels"]?.onPress = { [weak self] in self?.showLevels() }
        buttonsByName["rules"]?.onPress = { [weak self] in self?.showRules() }
        buttonsByName["play"]?.onPress = { [weak self] in self?.startPlay(player: 1) }
        buttonsByName["mode"]?.onPress = { [weak self] in self?.cycleMode() }
        buttonsByName["rotate"]?.onPress = { [weak self] in
            guard let self = self else { return }
            self.rotation = (self.rotation + 1) % 4
            self.hud.toast("Поворот: \(self.rotation * 90)°")
        }
        buttonsByName["model"]?.onPress = { [weak self] in self?.saveAsPrefab() }
        buttonsByName["save"]?.onPress = { [weak self] in self?.saveLevel() }
        buttonsByName["jump"]?.onPress = { [weak self] in self?.jump() }
        buttonsByName["stop"]?.onPress = { [weak self] in self?.stopPlay() }
        buttonsByName["char"]?.onPress = { [weak self] in self?.openCharacterEditor() }
        buildPalette()
        buildColors()
        updateModeUI()
    }

    private func layoutHud() {
        let s = Layout.scale
        let w = hud.size.width / 2
        let h = hud.size.height / 2
        let top = h - max(hud.insets.top, 12) - 34 * s
        let right = w - hud.insets.right
        let left = -w + hud.insets.left
        let order = ["back", "levels", "rules", "save", "model", "char"]
        for (i, name) in order.enumerated() {
            buttonsByName[name]?.position = CGPoint(x: left + 36 * s + CGFloat(i) * 62 * s, y: top)
        }
        buttonsByName["play"]?.position = CGPoint(x: right - 40 * s, y: top)
        buttonsByName["stop"]?.position = CGPoint(x: right - 40 * s, y: top)
        buttonsByName["mode"]?.position = CGPoint(x: right - 40 * s, y: top - 90 * s)
        buttonsByName["rotate"]?.position = CGPoint(x: right - 40 * s, y: top - 170 * s)
        buttonsByName["jump"]?.position = CGPoint(x: right - 70 * s, y: -h + max(hud.insets.bottom, 10) + 80 * s)
        hud.titleLabel.position = CGPoint(x: 0, y: top - 62 * s)
        hud.infoLabel.position = CGPoint(x: 0, y: top - 84 * s)
        hud.palette.position = CGPoint(x: 0, y: -h + max(hud.insets.bottom, 10) + 40 * s)
        hud.colorRow.position = CGPoint(x: 0, y: -h + max(hud.insets.bottom, 10) + 96 * s)
        hud.joystick.position = hud.joystickRest
        buildPalette()
        buildColors()
    }

    private var paletteItems: [(String, String, Tool)] {
        var items = PieceKind.allCases.map { ($0.icon, $0.title, Tool.piece($0)) }
        for (i, p) in CreatorStore.prefabs.enumerated() { items.append(("🧩", p.name, Tool.prefab(i))) }
        return items
    }

    private func buildPalette() {
        hud.palette.removeAllChildren()
        let s = Layout.scale
        let slot = 52 * s
        let perPage = max(4, Int((hud.size.width - 80) / slot) - 1)
        let items = paletteItems
        let pages = max(1, Int(ceil(Double(items.count) / Double(perPage))))
        paletteIndex %= pages
        let page = Array(items.dropFirst(paletteIndex * perPage).prefix(perPage))
        let total = CGFloat(page.count + 1) * slot
        for (i, item) in page.enumerated() {
            let n = SKNode()
            n.name = "pal:\(paletteIndex * perPage + i)"
            n.position = CGPoint(x: -total / 2 + slot * (CGFloat(i) + 0.5), y: 0)
            let bg = SKShapeNode(rectOf: CGSize(width: slot - 6, height: slot - 6), cornerRadius: 10)
            bg.fillColor = SKColor(white: 0, alpha: 0.5)
            bg.strokeColor = isSelected(item.2) ? SKColor(hex: 0xFFD23C) : SKColor(white: 1, alpha: 0.3)
            bg.lineWidth = isSelected(item.2) ? 4 : 2
            n.addChild(bg)
            n.addChild(SKLabelNode.emoji(item.0, size: slot * 0.5))
            hud.palette.addChild(n)
        }
        let more = SKLabelNode.make("▶", size: 22 * s, color: .white, font: Fonts.main)
        more.name = "pal:more"
        more.position = CGPoint(x: total / 2 - slot / 2, y: 0)
        hud.palette.addChild(more)
    }

    private func isSelected(_ t: Tool) -> Bool {
        switch (t, tool) {
        case (.piece(let a), .piece(let b)): return a == b
        case (.prefab(let a), .prefab(let b)): return a == b
        default: return false
        }
    }

    private func buildColors() {
        hud.colorRow.removeAllChildren()
        let s = Layout.scale
        let slot = 34 * s
        let total = CGFloat(CreatorPalette.colors.count) * slot
        for (i, c) in CreatorPalette.colors.enumerated() {
            let dot = SKShapeNode(circleOfRadius: slot * 0.38)
            dot.fillColor = SKColor(hex: c)
            dot.strokeColor = i == color ? .white : SKColor(white: 1, alpha: 0.2)
            dot.lineWidth = i == color ? 4 : 1
            dot.position = CGPoint(x: -total / 2 + slot * (CGFloat(i) + 0.5), y: 0)
            dot.name = "col:\(i)"
            hud.colorRow.addChild(dot)
        }
    }

    private func updateModeUI() {
        let playing = mode == .play
        for name in ["levels", "rules", "save", "model", "mode", "rotate", "play", "char"] { buttonsByName[name]?.isHidden = playing }
        buttonsByName["jump"]?.isHidden = !playing
        buttonsByName["stop"]?.isHidden = !playing
        hud.palette.isHidden = playing
        hud.colorRow.isHidden = playing
        hud.joystick.isHidden = !playing
        switch mode {
        case .build:
            buttonsByName["mode"]?.setIcon("🔨")
            buttonsByName["mode"]?.setCaption("Строю")
        case .erase:
            buttonsByName["mode"]?.setIcon("🧽")
            buttonsByName["mode"]?.setCaption("Удаляю")
        case .paint:
            buttonsByName["mode"]?.setIcon("🖌")
            buttonsByName["mode"]?.setCaption("Крашу")
        case .play:
            break
        }
        hud.titleLabel.text = playing ? "▶️ \(level.name) — Игрок \(currentPlayer)" : "✏️ \(level.name)"
        hud.infoLabel.text = playing ? "" : "Деталей: \(level.pieces.count)  ·  \(level.rules.goal.title)"
    }

    private func cycleMode() {
        switch mode {
        case .build: mode = .erase
        case .erase: mode = .paint
        default: mode = .build
        }
        updateModeUI()
        SoundEngine.shared.click()
    }

    // MARK: Уровень

    private func rebuildLevel() {
        levelRoot.childNodes.forEach { $0.removeFromParentNode() }
        nodes.removeAll()
        for (i, p) in level.pieces.enumerated() {
            let n = PieceBuilder.node(for: p)
            n.name = "piece:\(i)"
            levelRoot.addChildNode(n)
            nodes.append(n)
        }
        updateModeUI()
    }

    private func key(_ x: Int, _ y: Int, _ z: Int) -> String { "\(x),\(y),\(z)" }

    private func occupied(_ x: Int, _ y: Int, _ z: Int) -> Bool {
        level.pieces.contains { $0.x == x && $0.y == y && $0.z == z }
    }

    private func place(at x: Int, _ y: Int, _ z: Int) {
        switch tool {
        case .piece(let kind):
            guard !occupied(x, y, z), level.pieces.count < 2500 else { return }
            if kind == .spawn { level.pieces.removeAll { $0.kind == .spawn } }
            level.pieces.append(Piece(kind: kind, x: x, y: y, z: z, rot: rotation, color: color))
            SoundEngine.shared.place()
        case .prefab(let i):
            let list = CreatorStore.prefabs
            guard i < list.count else { return }
            let minY = list[i].pieces.map { $0.y }.min() ?? 0
            for p in list[i].pieces where !occupied(x + p.x, y + p.y - minY, z + p.z) {
                var q = p
                q.x += x
                q.y = y + p.y - minY
                q.z += z
                level.pieces.append(q)
            }
            SoundEngine.shared.place()
            SoundEngine.shared.success()
        }
        rebuildLevel()
    }

    private func handleEditorTap(_ point: CGPoint) {
        let hits = scnView.hitTest(point, options: [SCNHitTestOption.searchMode: SCNHitTestSearchMode.closest.rawValue])
        guard let hit = hits.first else { return }
        var n: SCNNode? = hit.node
        var pieceIndex: Int?
        while let c = n {
            if let name = c.name, name.hasPrefix("piece:"), let i = Int(name.dropFirst(6)) { pieceIndex = i; break }
            n = c.parent
        }
        switch mode {
        case .build:
            if let i = pieceIndex {
                let p = level.pieces[i]
                let nrm = hit.worldNormal
                var dx = 0, dy = 0, dz = 0
                if abs(nrm.y) > abs(nrm.x) && abs(nrm.y) > abs(nrm.z) { dy = nrm.y > 0 ? 1 : -1 }
                else if abs(nrm.x) > abs(nrm.z) { dx = nrm.x > 0 ? 1 : -1 }
                else { dz = nrm.z > 0 ? 1 : -1 }
                if !p.kind.isSolid { dy = 0; dx = 0; dz = 0; return }
                place(at: p.x + dx, p.y + dy, p.z + dz)
            } else {
                let w = hit.worldCoordinates
                place(at: Int(round(w.x)), 0, Int(round(w.z)))
            }
        case .erase:
            if let i = pieceIndex {
                level.pieces.remove(at: i)
                SoundEngine.shared.breakPart()
                rebuildLevel()
            }
        case .paint:
            if let i = pieceIndex {
                level.pieces[i].color = color
                SoundEngine.shared.click()
                rebuildLevel()
            }
        case .play:
            break
        }
    }

    private func saveLevel() {
        CreatorStore.save(level)
        hud.toast("💾 Сохранено: \(level.name)")
        SoundEngine.shared.success()
    }

    private func saveAsPrefab() {
        let solidPieces = level.pieces.filter { $0.kind != .spawn }
        guard !solidPieces.isEmpty else { return }
        let minX = solidPieces.map { $0.x }.min() ?? 0
        let minZ = solidPieces.map { $0.z }.min() ?? 0
        let minY = solidPieces.map { $0.y }.min() ?? 0
        let normalized = solidPieces.map { p -> Piece in
            var q = p
            q.x -= minX
            q.y -= minY
            q.z -= minZ
            return q
        }
        var list = CreatorStore.prefabs
        list.append(Prefab(name: "Модель \(list.count + 1)", pieces: normalized))
        CreatorStore.prefabs = list
        buildPalette()
        hud.showModal(title: "🧩 Модель сохранена", lines: ["«Модель \(list.count)» — \(normalized.count) деталей.", "Она появилась в конце палитры — ставь её одним нажатием."],
                      buttons: [("Отлично", SKColor(hex: 0x2EAA6A), {})])
    }

    private func showLevels() {
        let list = CreatorStore.levels
        var buttons: [(String, SKColor, () -> Void)] = list.prefix(5).map { doc in
            (doc.name, SKColor(hex: doc.id == level.id ? 0xFF7A2E : 0x3A8CFF), { [weak self] in
                self?.level = doc
                self?.rebuildLevel()
            })
        }
        buttons.append(("➕ Новый уровень", SKColor(hex: 0x2EAA6A), { [weak self] in
            guard let self = self else { return }
            self.level = CreatorStore.newLevel()
            CreatorStore.save(self.level)
            self.rebuildLevel()
        }))
        buttons.append(("🗑 Удалить текущий", SKColor(hex: 0xD8344A), { [weak self] in
            guard let self = self else { return }
            CreatorStore.delete(self.level.id)
            self.level = CreatorStore.levels.first ?? CreatorStore.newLevel()
            self.rebuildLevel()
        }))
        buttons.append(("Закрыть", SKColor(hex: 0x555566), {}))
        hud.showModal(title: "📂 Мои уровни", lines: ["Всего: \(list.count)"], buttons: buttons)
    }

    private func showRules() {
        let r = level.rules
        let speeds = ["Медленно", "Обычно", "Быстро"]
        let lives = r.lives >= 99 ? "∞" : "\(r.lives)"
        hud.showModal(title: "📜 Правила игры", lines: ["Нажимай, чтобы менять значения"], buttons: [
            ("Цель: \(r.goal.title)", SKColor(hex: 0x8A5CFF), { [weak self] in
                guard let self = self else { return }
                let all = GameRules.Goal.allCases
                self.level.rules.goal = all[(all.firstIndex(of: r.goal)! + 1) % all.count]
                self.showRules()
            }),
            ("Время: \(r.timeLimit == 0 ? "без лимита" : "\(r.timeLimit) сек")", SKColor(hex: 0x3A8CFF), { [weak self] in
                let options = [0, 30, 60, 90, 120, 180]
                self?.level.rules.timeLimit = options[((options.firstIndex(of: r.timeLimit) ?? 0) + 1) % options.count]
                self?.showRules()
            }),
            ("Жизни: \(lives)", SKColor(hex: 0xD8344A), { [weak self] in
                let options = [1, 3, 5, 99]
                self?.level.rules.lives = options[((options.firstIndex(of: r.lives) ?? 0) + 1) % options.count]
                self?.showRules()
            }),
            ("Гравитация: \(["Луна", "Земля", "Юпитер"][r.gravity])", SKColor(hex: 0x6B4A2B), { [weak self] in
                self?.level.rules.gravity = (r.gravity + 1) % 3
                self?.showRules()
            }),
            ("Скорость: \(speeds[r.speed])  ·  Прыжок: \(speeds[r.jump])", SKColor(hex: 0xFF7A2E), { [weak self] in
                self?.level.rules.speed = (r.speed + 1) % 3
                self?.level.rules.jump = (r.jump + 1) % 3
                self?.showRules()
            }),
            ("Игроков (по очереди): \(r.players)", SKColor(hex: 0xFF5FA8), { [weak self] in
                self?.level.rules.players = r.players % 4 + 1
                self?.showRules()
            }),
            ("Готово", SKColor(hex: 0x2EAA6A), { [weak self] in self?.updateModeUI() })
        ])
    }

    private func openCharacterEditor() {
        let editor = CharacterEditorViewController()
        editor.modalPresentationStyle = .fullScreen
        present(editor, animated: true)
    }

    private func exit() {
        link?.invalidate()
        link = nil
        SoundEngine.shared.stopAll()
        dismiss(animated: true)
    }

    // MARK: Игра по своим правилам

    private func startPlay(player number: Int) {
        if number == 1 { scores.removeAll() }
        currentPlayer = number
        mode = .play
        finished = false
        solid.removeAll()
        lava.removeAll()
        bounce.removeAll()
        for p in level.pieces {
            let k = key(p.x, p.y, p.z)
            if p.kind == .lava { lava.insert(k) }
            if p.kind == .bounce { bounce.insert(k) }
            if p.kind.isSolid && p.kind != .lava { solid.insert(k) }
        }
        rebuildLevel()
        coinsTotal = level.pieces.filter { $0.kind == .coin }.count
        coinsLeft = coinsTotal
        let spawn = level.pieces.first { $0.kind == .spawn }
        respawnPoint = SCNVector3(Float(spawn?.x ?? 0), Float(spawn?.y ?? 1), Float(spawn?.z ?? 0))
        pos = respawnPoint
        vel = SCNVector3Zero
        lives = level.rules.lives
        timer = Float(level.rules.timeLimit)
        player?.node.removeFromParentNode()
        let p = Character3D(look: CharacterLook.player)
        p.node.scale = SCNVector3(0.55, 0.55, 0.55)
        scene.rootNode.addChildNode(p.node)
        player = p
        updateModeUI()
        let intro = level.rules.players > 1 ? "Игрок \(number) из \(level.rules.players). Цель: \(level.rules.goal.title)" : level.rules.goal.title
        hud.toast("▶️ \(intro)")
        SoundEngine.shared.playMusic(.festival)
    }

    private func stopPlay() {
        mode = .build
        player?.node.removeFromParentNode()
        player = nil
        rebuildLevel()
        SoundEngine.shared.playMusic(.creator)
    }

    private func jump() {
        guard mode == .play, onGround else { return }
        vel.y = [5.5, 7, 9][level.rules.jump]
        onGround = false
        SoundEngine.shared.jump()
    }

    private func solidAt(_ x: Float, _ y: Float, _ z: Float) -> Bool {
        solid.contains(key(Int(round(x)), Int(floor(y)), Int(round(z))))
    }

    private func playStep(dt: Float) {
        guard let p = player, !finished else { return }
        let rules = level.rules
        let speed: Float = [3, 4.5, 6.5][rules.speed]
        let gravity: Float = [6, 18, 32][rules.gravity]
        let v = hud.joystick.vector
        let f = SCNVector3(sin(orbitYaw + .pi), 0, cos(orbitYaw + .pi))
        let r = SCNVector3(-f.z, 0, f.x)
        var move = r * Float(v.dx) + f * Float(v.dy)
        if move.flatLength > 0.01 {
            move = move * (speed / move.flatLength) * Float(min(1, hud.joystick.magnitude))
            yaw = atan2(move.x, move.z)
        }
        vel.x = move.x
        vel.z = move.z
        vel.y -= gravity * dt
        let radius: Float = 0.25
        var next = pos
        next.x += vel.x * dt
        if solidAt(next.x + (vel.x > 0 ? radius : -radius), pos.y + 0.1, pos.z) {
            if onGround && !solidAt(next.x + (vel.x > 0 ? radius : -radius), pos.y + 1.1, pos.z) && !solidAt(pos.x, pos.y + 1.9, pos.z) {
                pos.y += 1
                next.y = pos.y
            } else {
                next.x = pos.x
            }
        }
        next.z += vel.z * dt
        if solidAt(next.x, pos.y + 0.1, next.z + (vel.z > 0 ? radius : -radius)) {
            if onGround && !solidAt(next.x, pos.y + 1.1, next.z + (vel.z > 0 ? radius : -radius)) && !solidAt(pos.x, pos.y + 1.9, pos.z) {
                pos.y += 1
                next.y = pos.y
            } else {
                next.z = pos.z
            }
        }
        next.y = pos.y + vel.y * dt
        onGround = false
        if vel.y <= 0 && solidAt(next.x, next.y - 0.05, next.z) {
            next.y = floor(next.y - 0.05) + 1
            if vel.y < -6 { SoundEngine.shared.land() }
            vel.y = 0
            onGround = true
            let under = key(Int(round(next.x)), Int(floor(next.y - 0.6)), Int(round(next.z)))
            if bounce.contains(under) {
                vel.y = 14
                onGround = false
                SoundEngine.shared.jump()
            }
        } else if vel.y > 0 && solidAt(next.x, next.y + 0.9, next.z) {
            vel.y = 0
            next.y = pos.y
        }
        pos = next
        p.node.position = pos
        p.node.eulerAngles.y = yaw
        p.animate(dt: dt, speed: move.flatLength > 0.1 ? 1.5 : 0, airborne: !onGround)

        // Взаимодействия
        let cell = (Int(round(pos.x)), Int(floor(pos.y)), Int(round(pos.z)))
        for (i, piece) in level.pieces.enumerated() where abs(piece.x - cell.0) <= 0 && abs(piece.z - cell.2) <= 0 && (piece.y == cell.1 || piece.y == cell.1 - 1) {
            switch piece.kind {
            case .coin where !(nodes[i].isHidden):
                nodes[i].isHidden = true
                coinsLeft -= 1
                SoundEngine.shared.coin()
                if rules.goal == .collectAll && coinsLeft <= 0 { win() }
            case .checkpoint:
                let cp = SCNVector3(Float(piece.x), Float(piece.y), Float(piece.z))
                if cp.flatDistance(to: respawnPoint) > 0.5 || abs(cp.y - respawnPoint.y) > 0.5 {
                    respawnPoint = cp
                    hud.toast("🚩 Чекпоинт!")
                    SoundEngine.shared.success()
                }
            case .finish:
                if rules.goal == .reachFinish { win() }
            default:
                break
            }
        }
        if lava.contains(key(cell.0, cell.1 - 1, cell.2)) || lava.contains(key(cell.0, cell.1, cell.2)) || pos.y < -12 {
            loseLife()
        }
        if rules.timeLimit > 0 {
            timer -= dt
            if timer <= 0 {
                if rules.goal == .survive { win() } else { lose("Время вышло") }
            }
        }
        let livesText = rules.lives >= 99 ? "∞" : "\(lives)"
        var info = "❤️ \(livesText)"
        if rules.timeLimit > 0 { info += "   ⏱ \(Int(max(0, timer)))" }
        if coinsTotal > 0 { info += "   🪙 \(coinsTotal - coinsLeft)/\(coinsTotal)" }
        hud.infoLabel.text = info

        orbitCenter = orbitCenter.lerp(pos, min(1, dt * 6))
    }

    private func loseLife() {
        SoundEngine.shared.fail()
        if level.rules.lives < 99 { lives -= 1 }
        if lives <= 0 {
            lose("Жизни закончились")
            return
        }
        pos = respawnPoint
        vel = SCNVector3Zero
        hud.toast("💥 Осторожно! Назад к чекпоинту")
    }

    private func win() {
        guard !finished else { return }
        finished = true
        SoundEngine.shared.success()
        let used = Float(level.rules.timeLimit) - timer
        endRound(success: true, time: level.rules.timeLimit > 0 ? used : 0)
    }

    private func lose(_ reason: String) {
        guard !finished else { return }
        finished = true
        endRound(success: false, time: 0, reason: reason)
    }

    private func endRound(success: Bool, time: Float, reason: String = "") {
        let collected = coinsTotal - coinsLeft
        scores.append((currentPlayer, success ? time : 9999, collected))
        let players = level.rules.players
        if currentPlayer < players {
            hud.showModal(title: success ? "Игрок \(currentPlayer): ФИНИШ!" : "Игрок \(currentPlayer): \(reason)",
                          lines: ["Передай устройство следующему игроку"],
                          buttons: [("Игрок \(currentPlayer + 1), старт!", SKColor(hex: 0x2EAA6A), { [weak self] in
                              guard let self = self else { return }
                              self.startPlay(player: self.currentPlayer + 1)
                          })])
            return
        }
        if players > 1 {
            let ranked = scores.sorted { a, b in a.1 == b.1 ? a.2 > b.2 : a.1 < b.1 }
            let lines = ranked.enumerated().map { i, s -> String in
                let medal = ["🥇", "🥈", "🥉", "4."][min(i, 3)]
                let t = s.1 >= 9999 ? "не дошёл" : String(format: "%.1f с", s.1)
                return "\(medal) Игрок \(s.0): \(t), монет \(s.2)"
            }
            hud.showModal(title: "🏆 ИТОГИ ТУРНИРА", lines: lines, buttons: [
                ("Реванш", SKColor(hex: 0xFF7A2E), { [weak self] in self?.startPlay(player: 1) }),
                ("В редактор", SKColor(hex: 0x555566), { [weak self] in self?.stopPlay() })
            ])
        } else {
            let line = success ? (time > 0 ? String(format: "Время: %.1f с", time) : "Уровень пройден!") : reason
            hud.showModal(title: success ? "🏁 ПОБЕДА!" : "❌ ПОРАЖЕНИЕ", lines: [line, "Монет: \(collected)/\(coinsTotal)"], buttons: [
                ("Ещё раз", SKColor(hex: 0x2EAA6A), { [weak self] in self?.startPlay(player: 1) }),
                ("В редактор", SKColor(hex: 0x555566), { [weak self] in self?.stopPlay() })
            ])
        }
        if success { Save.shared.lights += 20 }
    }

    // MARK: Цикл и камера

    @objc private func tick(_ link: CADisplayLink) {
        let dt = Float(last == 0 ? 1.0 / 60 : min(link.timestamp - last, 1.0 / 20))
        last = link.timestamp
        SoundEngine.shared.update(dt: Double(dt))
        if mode == .play && hud.modal == nil { playStep(dt: dt) }
        let dist = mode == .play ? 9 : orbitDist
        let back = SCNVector3(sin(orbitYaw) * cos(orbitPitch), sin(orbitPitch), cos(orbitYaw) * cos(orbitPitch))
        camNode.position = orbitCenter + back * dist
        camNode.look(at: orbitCenter)
    }

    // MARK: Касания

    private func hudPoint(_ t: UITouch) -> CGPoint {
        let p = t.location(in: view)
        return CGPoint(x: p.x - view.bounds.width / 2, y: view.bounds.height / 2 - p.y)
    }

    func began(_ touches: Set<UITouch>) {
        for t in touches {
            let p = hudPoint(t)
            if let m = hud.modal {
                hud.pressButton(at: p, inside: m)
                continue
            }
            if let b = hud.buttons.first(where: { $0.touch == nil && $0.hitTest(p) }) {
                b.touch = t
                b.press()
                continue
            }
            if mode != .play, let hit = hud.nodes(at: p).compactMap({ $0.name ?? $0.parent?.name }).first(where: { $0.hasPrefix("pal:") || $0.hasPrefix("col:") }) {
                if hit == "pal:more" {
                    paletteIndex += 1
                } else if hit.hasPrefix("pal:"), let i = Int(hit.dropFirst(4)), i < paletteItems.count {
                    tool = paletteItems[i].2
                    mode = .build
                    updateModeUI()
                    hud.toast("\(paletteItems[i].0) \(paletteItems[i].1)")
                } else if hit.hasPrefix("col:"), let i = Int(hit.dropFirst(4)) {
                    color = i
                }
                buildPalette()
                buildColors()
                SoundEngine.shared.click()
                continue
            }
            if mode == .play && hud.joystick.touch == nil && p.x < 0 {
                hud.joystick.touch = t
                hud.joystick.begin(at: p)
                continue
            }
            if camTouch == nil {
                camTouch = t
                camLast = p
                camStart = p
            } else if mode != .play {
                pinchTouches = [camTouch!, t]
                lastPinch = 0
            }
        }
    }

    func moved(_ touches: Set<UITouch>) {
        for t in touches {
            let p = hudPoint(t)
            if t == hud.joystick.touch { hud.joystick.update(to: p) }
        }
        if pinchTouches.count == 2 {
            let a = hudPoint(pinchTouches[0])
            let b = hudPoint(pinchTouches[1])
            let d = a.distance(to: b)
            if lastPinch > 0 { orbitDist = (orbitDist - Float(d - lastPinch) * 0.06).clamped(6, 60) }
            lastPinch = d
            return
        }
        if let ct = camTouch, touches.contains(ct) {
            let p = hudPoint(ct)
            orbitYaw -= Float(p.x - camLast.x) * 0.008
            orbitPitch = (orbitPitch - Float(p.y - camLast.y) * 0.006).clamped(0.1, 1.45)
            camLast = p
        }
    }

    func ended(_ touches: Set<UITouch>) {
        for t in touches {
            if t == hud.joystick.touch { hud.joystick.end(rest: hud.joystickRest) }
            for b in hud.buttons where b.touch == t { b.release() }
            if pinchTouches.contains(t) { pinchTouches.removeAll() }
            if t == camTouch {
                let p = hudPoint(t)
                if mode != .play && p.distance(to: camStart) < 10 {
                    handleEditorTap(t.location(in: view))
                }
                camTouch = nil
            }
        }
    }
}

// MARK: - Редактор персонажа

final class CharacterEditorViewController: UIViewController, TouchRouting {
    var onDone: ((CharacterLook) -> Void)?
    private var scnView: TouchSCNView!
    private let scene = SCNScene()
    private var look = CharacterLook.player
    private var character: Character3D!
    private var hud: SKScene!
    private let turntable = SCNNode()

    override func loadView() {
        let v = TouchSCNView(frame: UIScreen.main.bounds)
        v.touchDelegate = self
        v.antialiasingMode = .multisampling4X
        scnView = v
        view = v
    }

    override var prefersStatusBarHidden: Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        scnView.scene = scene
        scene.background.contents = Sky.gradient(UIColor(rgb: 0x1A1440), UIColor(rgb: 0x8A5CFF))
        let cam = SCNNode()
        cam.camera = SCNCamera()
        cam.position = SCNVector3(0, 1.3, 4.2)
        cam.look(at: SCNVector3(0, 1.0, 0))
        scene.rootNode.addChildNode(cam)
        scnView.pointOfView = cam
        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.intensity = 1300
        key.eulerAngles = SCNVector3(-0.6, 0.5, 0)
        scene.rootNode.addChildNode(key)
        let amb = SCNNode()
        amb.light = SCNLight()
        amb.light?.type = .ambient
        amb.light?.intensity = 500
        scene.rootNode.addChildNode(amb)
        let podium = Parts.cyl(1.2, 0.2, Mat.glow(0x4FF0FF))
        podium.opacity = 0.5
        podium.position = SCNVector3(0, -0.1, 0)
        scene.rootNode.addChildNode(podium)
        character = Character3D(look: look)
        turntable.addChildNode(character.node)
        scene.rootNode.addChildNode(turntable)
        turntable.runAction(.repeatForever(.rotateBy(x: 0, y: 1, z: 0, duration: 4)))
        Layout.update(for: view.bounds.size)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        Layout.update(for: view.bounds.size)
        buildHud()
    }

    private func buildHud() {
        let size = view.bounds.size
        let h = SKScene(size: size)
        h.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        h.backgroundColor = .clear
        let s = Layout.scale
        let rows: [(String, String, () -> Void)] = [
            ("Кожа", "\(look.skin + 1)", { self.look.skin = (self.look.skin + 1) % CharacterLook.skins.count }),
            ("Причёска", CharacterLook.hairNames[look.hair], { self.look.hair = (self.look.hair + 1) % CharacterLook.hairNames.count }),
            ("Цвет волос", "\(look.hairColor + 1)", { self.look.hairColor = (self.look.hairColor + 1) % CharacterLook.hairColors.count }),
            ("Верх", "\(look.shirt + 1)", { self.look.shirt = (self.look.shirt + 1) % CharacterLook.clothes.count }),
            ("Низ", "\(look.pants + 1)", { self.look.pants = (self.look.pants + 1) % CharacterLook.clothes.count }),
            ("Обувь", "\(look.shoes + 1)", { self.look.shoes = (self.look.shoes + 1) % CharacterLook.clothes.count }),
            ("Голова", CharacterLook.hatNames[look.hat], { self.look.hat = (self.look.hat + 1) % CharacterLook.hatNames.count }),
            ("Аксессуар", CharacterLook.accessoryNames[look.accessory], { self.look.accessory = (self.look.accessory + 1) % CharacterLook.accessoryNames.count }),
            ("Рост", String(format: "%.0f%%", look.height * 100), { self.look.height = self.look.height >= 1.14 ? 0.86 : self.look.height + 0.04 }),
            ("Телосложение", String(format: "%.0f%%", look.build * 100), { self.look.build = self.look.build >= 1.24 ? 0.86 : self.look.build + 0.06 })
        ]
        let compact = size.width < 500
        let colX: CGFloat = compact ? 0 : -size.width / 2 + 160 * s
        let startY: CGFloat = compact ? -size.height / 2 + 330 * s : size.height / 2 - 120 * s
        let title = SKLabelNode.make("РЕДАКТОР ПЕРСОНАЖА", size: 20 * s, color: .white, font: Fonts.main)
        title.position = CGPoint(x: 0, y: size.height / 2 - 50 * s)
        h.addChild(title)
        for (i, row) in rows.enumerated() {
            let col = compact ? CGFloat(i % 2) : 0
            let r = compact ? CGFloat(i / 2) : CGFloat(i)
            let x = compact ? (col == 0 ? -size.width / 4 : size.width / 4) : colX
            let action = row.2
            let b = Button("\(row.0): \(row.1)", width: compact ? min(180, (size.width / s) / 2 - 12) : 260, height: 44,
                           color: SKColor(hex: 0x3A2E6B), textColor: .white, fontSize: 13) { [weak self] in
                action()
                self?.refresh()
            }
            b.position = CGPoint(x: x, y: startY - r * 52 * s)
            h.addChild(b)
        }
        let random = Button("Случайно", icon: "🎲", width: 160, height: 50, color: SKColor(hex: 0xFF7A2E), fontSize: 16) { [weak self] in
            guard let self = self else { return }
            let name = self.look.name
            self.look = CharacterLook.random(seed: Int.random(in: 0...99999))
            self.look.name = name
            self.refresh()
        }
        random.position = CGPoint(x: -95 * s, y: -size.height / 2 + 50 * s)
        h.addChild(random)
        let done = Button("Готово", icon: "✅", width: 160, height: 50, color: SKColor(hex: 0x2EAA6A), fontSize: 16) { [weak self] in
            guard let self = self else { return }
            CharacterLook.player = self.look
            self.onDone?(self.look)
            self.dismiss(animated: true)
        }
        done.position = CGPoint(x: 95 * s, y: -size.height / 2 + 50 * s)
        h.addChild(done)
        hud = h
        scnView.overlaySKScene = h
    }

    private func refresh() {
        character.apply(look)
        SoundEngine.shared.click()
        buildHud()
    }

    func began(_ touches: Set<UITouch>) {
        guard let t = touches.first, let h = hud else { return }
        let p = t.location(in: view)
        h.pressButton(at: CGPoint(x: p.x - view.bounds.width / 2, y: view.bounds.height / 2 - p.y))
    }

    func moved(_ touches: Set<UITouch>) {}
    func ended(_ touches: Set<UITouch>) {}
}
