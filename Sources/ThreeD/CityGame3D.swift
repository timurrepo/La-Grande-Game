//
//  CityGame3D.swift
//  ГРАНДЕ-СИТИ — открытый 3D-мир в духе GTA (12+, без насилия).
//  Персонаж от третьего лица, машины, трафик, прохожие и животные, погода, день и ночь,
//  интерьеры, секретные локации, динамические квесты, городские события и фестивали,
//  розыск и погони, разрушаемые объекты. Звук — процедурный (SoundEngine).
//

import SceneKit
import SpriteKit
import UIKit

// MARK: - Прохожие и животные

final class NPC3D {
    let character: Character3D
    let name: String
    let pitch: Double
    var loop: (Float, Float, Float, Float)
    var t: Float
    var speed: Float
    var direction: Float
    var isQuestGiver = false
    var marker: SCNNode?
    var scaredTimer: Float = 0
    var dodge = SCNVector3Zero
    var talkCooldown: Float = 0
    var isCelebrity = false

    init(character: Character3D, name: String, loop: (Float, Float, Float, Float)) {
        self.character = character
        self.name = name
        self.loop = loop
        t = Float.rand(0, 200)
        speed = Float.rand(1.1, 1.8)
        direction = Bool.random() ? 1 : -1
        pitch = Double.random(in: 160...420)
    }

    func position(on y: Float = 0.2) -> (SCNVector3, Float) {
        let (x0, z0, x1, z1) = loop
        let w = x1 - x0, h = z1 - z0
        let perimeter = 2 * (w + h)
        var d = t.truncatingRemainder(dividingBy: perimeter)
        if d < 0 { d += perimeter }
        if d < w { return (SCNVector3(x0 + d, y, z0), direction > 0 ? .pi / 2 : -.pi / 2) }
        d -= w
        if d < h { return (SCNVector3(x1, y, z0 + d), direction > 0 ? 0 : .pi) }
        d -= h
        if d < w { return (SCNVector3(x1 - d, y, z1), direction > 0 ? -.pi / 2 : .pi / 2) }
        d -= w
        return (SCNVector3(x0, y, z1 - d), direction > 0 ? .pi : 0)
    }
}

final class Animal3D {
    enum Kind { case dog, cat, bird, gull }
    let kind: Kind
    let node = SCNNode()
    var center: SCNVector3
    var angle: Float = Float.rand(0, 6.28)
    var radius: Float
    private var legs: [SCNNode] = []
    private var wings: [SCNNode] = []
    private var phase: Float = 0

    init(kind: Kind, center: SCNVector3) {
        self.kind = kind
        self.center = center
        radius = kind == .bird || kind == .gull ? Float.rand(8, 18) : Float.rand(3, 7)
        switch kind {
        case .dog, .cat:
            let fur = Mat.color(kind == .dog ? [0xA8693F, 0xE8C070, 0x2A1A10][Int.random(in: 0..<3)] : [0x3A3A3A, 0xE8A05A, 0xF4F4F4][Int.random(in: 0..<3)])
            let sz: Float = kind == .dog ? 1 : 0.7
            let body = Parts.box(CGFloat(0.35 * sz), CGFloat(0.3 * sz), CGFloat(0.75 * sz), fur, chamfer: 0.08)
            body.position = SCNVector3(0, 0.45 * sz, 0)
            node.addChildNode(body)
            let head = Parts.box(CGFloat(0.3 * sz), CGFloat(0.28 * sz), CGFloat(0.3 * sz), fur, chamfer: 0.08)
            head.position = SCNVector3(0, 0.65 * sz, 0.45 * sz)
            node.addChildNode(head)
            for side in [-1.0, 1.0] as [Float] {
                let ear = Parts.box(CGFloat(0.07 * sz), CGFloat(0.14 * sz), CGFloat(0.05 * sz), fur)
                ear.position = SCNVector3(side * 0.1 * sz, 0.82 * sz, 0.42 * sz)
                node.addChildNode(ear)
            }
            let tail = Parts.capsule(CGFloat(0.04 * sz), CGFloat(0.35 * sz), fur)
            tail.position = SCNVector3(0, 0.6 * sz, -0.45 * sz)
            tail.eulerAngles.x = -0.8
            node.addChildNode(tail)
            for (x, z) in [(-1.0, 1.0), (1.0, 1.0), (-1.0, -1.0), (1.0, -1.0)] as [(Float, Float)] {
                let pivot = SCNNode()
                pivot.position = SCNVector3(x * 0.12 * sz, 0.32 * sz, z * 0.25 * sz)
                let leg = Parts.box(CGFloat(0.08 * sz), CGFloat(0.3 * sz), CGFloat(0.08 * sz), fur)
                leg.position = SCNVector3(0, -0.15 * sz, 0)
                pivot.addChildNode(leg)
                node.addChildNode(pivot)
                legs.append(pivot)
            }
        case .bird, .gull:
            let color: UInt32 = kind == .gull ? 0xF4F4F4 : [0x3A8CFF, 0xD8344A, 0x5A4A3A][Int.random(in: 0..<3)]
            let body = Parts.sphere(0.15, Mat.color(color))
            body.scale = SCNVector3(1, 0.8, 1.6)
            node.addChildNode(body)
            for side in [-1.0, 1.0] as [Float] {
                let pivot = SCNNode()
                pivot.position = SCNVector3(side * 0.1, 0, 0)
                let wing = Parts.box(0.35, 0.02, 0.18, Mat.color(color))
                wing.position = SCNVector3(side * 0.17, 0, 0)
                pivot.addChildNode(wing)
                node.addChildNode(pivot)
                wings.append(pivot)
            }
        }
    }

    func update(dt: Float) {
        phase += dt * (kind == .bird || kind == .gull ? 14 : 9)
        let speed: Float = kind == .bird || kind == .gull ? 0.5 : 0.35
        angle += dt * speed
        let y: Float = kind == .bird || kind == .gull ? 9 + sin(angle * 2) * 2 : 0.2
        node.position = SCNVector3(center.x + cos(angle) * radius, y, center.z + sin(angle) * radius)
        node.eulerAngles.y = -angle
        for (i, leg) in legs.enumerated() { leg.eulerAngles.x = sin(phase + Float(i % 2) * .pi) * 0.5 }
        for (i, w) in wings.enumerated() { w.eulerAngles.z = sin(phase) * 0.7 * (i == 0 ? 1 : -1) }
    }
}

// MARK: - Квесты и события

struct Quest3D {
    enum Kind { case courier, chase, photo, lost, race }
    let kind: Kind
    let title: String
    let giver: String
    var targets: [SCNVector3]
    var index = 0
    var timer: Float
    let reward: Int
}

enum CityEvent3D: CaseIterable {
    case festival, meteor, market, celebrity, storm, blackout, flashMob

    var title: String {
        switch self {
        case .festival: return "ФЕСТИВАЛЬ НЕОНА"
        case .meteor: return "МЕТЕОРИТ!"
        case .market: return "НОЧНОЙ РЫНОК"
        case .celebrity: return "В ГОРОДЕ ЗВЕЗДА"
        case .storm: return "ШТОРМОВОЕ ПРЕДУПРЕЖДЕНИЕ"
        case .blackout: return "БЛЭКАУТ"
        case .flashMob: return "ФЛЕШМОБ"
        }
    }
}

// MARK: - Контроллер

final class CityGameViewController: UIViewController, TouchRouting {
    private var scnView: TouchSCNView!
    private let scene = SCNScene()
    private let world = CityWorld()
    private var hud: Hud3D!
    private var link: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0

    // Игрок
    private let player = Character3D(look: CharacterLook.player)
    private var playerPos = SCNVector3(60, 0.2, 40)
    private var playerYaw: Float = 0
    private var vy: Float = 0
    private var onGround = true
    private var car: Car3D?
    private var indoors: Door.Place?
    private var returnPoint = SCNVector3Zero
    private var lastSurfaceStep: Float = 0

    // Камера
    private let camNode = SCNNode()
    private var camYaw: Float = 0
    private var camPitch: Float = 0.35
    private var camTouch: UITouch?
    private var camTouchLast: CGPoint = .zero
    private var camManualTimer: Float = 0

    // Свет и погода
    private let sun = SCNNode()
    private let ambient = SCNNode()
    private var lampLights: [SCNNode] = []
    private var dayTime: Float = 0.38
    private var weather: Weather = .clear
    private var weatherTimer: Float = 120
    private var rainNode: SCNNode?
    private var skyTimer: Float = 0
    private var lightning: Float = 0

    // Население
    private var cars: [Car3D] = []
    private var npcs: [NPC3D] = []
    private var animals: [Animal3D] = []
    private var dancers: [Character3D] = []
    private let headlight = Mat.nightGlow(0xFFF6D0)

    // Игровые системы
    private var quest: Quest3D?
    private var questMarkers: [SCNNode] = []
    private var chaseCar: Car3D?
    private var event: CityEvent3D?
    private var eventTimer: Float = 45
    private var eventTime: Float = 0
    private var eventNodes: [SCNNode] = []
    private var eventCenter: SCNVector3?
    private var festivalStay: Float = 0
    private var wanted: Float = 0
    private var calmTimer: Float = 0
    private var bustTimer: Float = 0
    private var policeTimer: Float = 0
    private var crystals: [(Int, SCNNode)] = []
    private var currentDistrict: District?
    private var buttonsByName: [String: ActionButton] = [:]
    private var sprintHeld = false
    private var questCooldown: Float = 0

    private var me: SCNVector3 { car?.node.position ?? playerPos }

    // MARK: - Жизненный цикл

    override func loadView() {
        let v = TouchSCNView(frame: UIScreen.main.bounds)
        v.touchDelegate = self
        v.isMultipleTouchEnabled = true
        v.antialiasingMode = .multisampling2X
        v.preferredFramesPerSecond = 60
        v.backgroundColor = .black
        scnView = v
        view = v
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        SoundEngine.shared.start()
        Layout.update(for: view.bounds.size)
        scnView.scene = scene
        setupWorld()
        setupHUD()
        lastTimestamp = 0
        link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link?.add(to: .main, forMode: .common)
        hud.banner("ГРАНДЕ-СИТИ", sub: "Открытый мир. Ищи «!» — там работа. Секретные порталы светятся фиолетовым.", emoji: "🌆")
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard hud != nil else { return }
        Layout.update(for: view.bounds.size)
        hud.size = view.bounds.size
        if #available(iOS 11.0, *) { hud.insets = view.safeAreaInsets }
        hud.layout()
        layoutButtons()
    }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .all }

    private func close() {
        link?.invalidate()
        link = nil
        SoundEngine.shared.stopAll()
        SoundEngine.shared.setMotor(active: false, speed: 0)
        dismiss(animated: true)
    }

    // MARK: - Подготовка мира

    private func setupWorld() {
        world.build()
        scene.rootNode.addChildNode(world.root)

        let sunLight = SCNLight()
        sunLight.type = .directional
        sunLight.castsShadow = true
        sunLight.shadowMode = .deferred
        sunLight.shadowColor = UIColor(white: 0, alpha: 0.45)
        sunLight.orthographicScale = 60
        sunLight.shadowMapSize = CGSize(width: 1024, height: 1024)
        sun.light = sunLight
        scene.rootNode.addChildNode(sun)

        let amb = SCNLight()
        amb.type = .ambient
        ambient.light = amb
        scene.rootNode.addChildNode(ambient)

        for _ in 0..<6 {
            let l = SCNLight()
            l.type = .omni
            l.color = UIColor(rgb: 0xFFDDA0)
            l.attenuationStartDistance = 2
            l.attenuationEndDistance = 16
            l.intensity = 0
            let n = SCNNode()
            n.light = l
            scene.rootNode.addChildNode(n)
            lampLights.append(n)
        }

        let cam = SCNCamera()
        cam.zFar = 900
        cam.fieldOfView = 62
        if #available(iOS 11.0, *) {
            cam.wantsHDR = false
        }
        camNode.camera = cam
        scene.rootNode.addChildNode(camNode)
        scnView.pointOfView = camNode

        scene.fogColor = UIColor(rgb: 0xCDEBFF)
        scene.fogStartDistance = 120
        scene.fogEndDistance = 320

        playerPos = SCNVector3(world.roadCenter(3) + 4, 0.2, world.roadCenter(1) + 2)
        player.node.position = playerPos
        scene.rootNode.addChildNode(player.node)

        spawnTraffic()
        spawnNPCs()
        spawnAnimals()
        loadCrystals()
        applySky(force: true)
    }

    private func spawnTraffic() {
        for i in 0..<26 {
            let kinds: [Car3D.Kind] = [.sedan, .sedan, .taxi, .sport, .pickup, .bus, .sedan]
            let c = Car3D(kind: kinds[i % kinds.count], headlight: headlight)
            placeOnRoad(c)
            scene.rootNode.addChildNode(c.node)
            cars.append(c)
        }
        for i in 0..<4 {
            let c = Car3D(kind: i == 0 ? .sport : .sedan, headlight: headlight)
            c.isParked = true
            c.cruise = 0
            c.heading = .pi / 2
            c.node.position = SCNVector3(playerPos.x + 6 + Float(i) * 5.5, 0, playerPos.z - 4)
            c.sync(dt: 0)
            scene.rootNode.addChildNode(c.node)
            cars.append(c)
        }
    }

    private func placeOnRoad(_ c: Car3D) {
        let lane = world.road / 4
        let line = Int.random(in: 0...world.blocks)
        let along = Float.rand(world.road, world.mapSize - world.road)
        let center = world.roadCenter(line)
        c.dir = Int.random(in: 0..<4)
        switch c.dir {
        case 0: c.node.position = SCNVector3(center - lane, 0, along)
        case 2: c.node.position = SCNVector3(center + lane, 0, along)
        case 1: c.node.position = SCNVector3(along, 0, center + lane)
        default: c.node.position = SCNVector3(along, 0, center - lane)
        }
        c.heading = heading(for: c.dir)
        c.speed = c.cruise
        c.sync(dt: 0)
    }

    private func heading(for dir: Int) -> Float {
        switch dir {
        case 0: return 0
        case 1: return .pi / 2
        case 2: return .pi
        default: return -.pi / 2
        }
    }

    private let firstNames = ["Макс", "Ирма", "Дэн", "Лера", "Марко", "Соня", "Тимур", "Ева", "Арс", "Кира", "Лео", "Вика", "Ник", "Ада", "Рэй"]
    private let lastNames = ["Вольт", "Кейдж", "Новак", "Рэйн", "Стоун", "Блэйз", "Корт", "Вэнс"]

    private func spawnNPCs() {
        for i in 0..<36 {
            guard let loop = world.sidewalkLoops.randomElement() else { continue }
            let c = Character3D(look: CharacterLook.random(seed: i * 7 + 3))
            let name = "\(firstNames.randomElement() ?? "Макс") \(lastNames.randomElement() ?? "Вольт")"
            let npc = NPC3D(character: c, name: name, loop: loop)
            npc.isQuestGiver = i % 6 == 0
            if npc.isQuestGiver { addQuestMarker(to: npc) }
            scene.rootNode.addChildNode(c.node)
            npcs.append(npc)
        }
    }

    private func addQuestMarker(to npc: NPC3D) {
        let mark = Parts.text("!", size: 1, Mat.glow(0xFFD23C))
        mark.position = SCNVector3(0, 2.3, 0)
        mark.runAction(.repeatForever(.sequence([.moveBy(x: 0, y: 0.3, z: 0, duration: 0.5), .moveBy(x: 0, y: -0.3, z: 0, duration: 0.5)])))
        let billboard = SCNBillboardConstraint()
        billboard.freeAxes = .Y
        mark.constraints = [billboard]
        npc.character.node.addChildNode(mark)
        npc.marker = mark
    }

    private func spawnAnimals() {
        for loop in world.sidewalkLoops.prefix(49) {
            let center = SCNVector3((loop.0 + loop.2) / 2, 0, (loop.1 + loop.3) / 2)
            let d = world.district(at: center)
            var kinds: [Animal3D.Kind] = []
            switch d {
            case .park: kinds = [.dog, .dog, .bird, .bird, .cat]
            case .hills: kinds = [.dog, .cat, .bird]
            case .docks: kinds = [.gull, .gull]
            default: if Int.random(in: 0..<3) == 0 { kinds = [.cat, .bird] }
            }
            for k in kinds {
                let a = Animal3D(kind: k, center: center)
                scene.rootNode.addChildNode(a.node)
                animals.append(a)
            }
        }
    }

    // MARK: - HUD

    private func setupHUD() {
        hud = Hud3D(size: view.bounds.size)
        scnView.overlaySKScene = hud
        hud.drawRoads(count: world.blocks, center: { [weak self] in self?.world.roadCenter($0) ?? 0 }, mapSize: world.mapSize)

        let specs: [(String, String, String, SKColor, CGFloat)] = [
            ("jump", "⬆️", "Прыжок", SKColor(hex: 0x3A8CFF), 74),
            ("sprint", "🏃", "Бег", SKColor(hex: 0x2EAA6A), 60),
            ("action", "🚗", "Сесть", SKColor(hex: 0xFF7A2E), 78),
            ("horn", "📯", "Гудок", SKColor(hex: 0x8A5CFF), 54),
            ("menu", "⏸", "", SKColor(hex: 0x555566), 46),
            ("talk", "💬", "Говорить", SKColor(hex: 0xFF5FA8), 60)
        ]
        for spec in specs {
            let b = ActionButton(icon: spec.1, caption: spec.2.isEmpty ? nil : spec.2, diameter: spec.4, color: spec.3)
            hud.addButton(b)
            buttonsByName[spec.0] = b
        }
        buttonsByName["jump"]?.onPress = { [weak self] in self?.jump() }
        buttonsByName["sprint"]?.onPress = { [weak self] in self?.sprintHeld = true }
        buttonsByName["sprint"]?.onRelease = { [weak self] in self?.sprintHeld = false }
        buttonsByName["action"]?.onPress = { [weak self] in self?.contextAction() }
        buttonsByName["horn"]?.onPress = { [weak self] in self?.honk() }
        buttonsByName["menu"]?.onPress = { [weak self] in self?.pauseMenu() }
        buttonsByName["talk"]?.onPress = { [weak self] in self?.talk() }
        hud.layout()
        layoutButtons()
    }

    private func layoutButtons() {
        let w = hud.size.width / 2
        let h = hud.size.height / 2
        let s = Layout.scale
        let right = w - hud.insets.right
        let bottom = -h + max(hud.insets.bottom, 10)
        buttonsByName["action"]?.position = CGPoint(x: right - 70 * s, y: bottom + 80 * s)
        buttonsByName["jump"]?.position = CGPoint(x: right - 160 * s, y: bottom + 55 * s)
        buttonsByName["sprint"]?.position = CGPoint(x: right - 155 * s, y: bottom + 145 * s)
        buttonsByName["horn"]?.position = CGPoint(x: right - 155 * s, y: bottom + 145 * s)
        buttonsByName["talk"]?.position = CGPoint(x: right - 70 * s, y: bottom + 185 * s)
        buttonsByName["menu"]?.position = CGPoint(x: -w + hud.insets.left + 34 * s, y: h - max(hud.insets.top, 16) - 30 * s)
    }

    private func pauseMenu() {
        let found = foundSecrets.count
        hud.showModal(title: "ГРАНДЕ-СИТИ", lines: [
            "Искры: \(Save.shared.lights) ✨",
            "Секретные локации: \(found)/\(world.secrets.count)",
            "Кристаллы метеоритов: \(crystals.count)",
            "Погода: \(weather.icon) \(weather.title)"
        ], buttons: [
            ("Продолжить", SKColor(hex: 0x2EAA6A), {}),
            (SoundEngine.shared.enabled ? "Звук: вкл" : "Звук: выкл", SKColor(hex: 0x3A8CFF), {
                SoundEngine.shared.enabled.toggle()
            }),
            ("Редактор персонажа", SKColor(hex: 0xFF5FA8), { [weak self] in self?.openCharacterEditor() }),
            ("🎲 Случайный человек", SKColor(hex: 0xFF7A2E), { [weak self] in
                let look = CharacterLook.random(seed: Int.random(in: 0...999_999))
                CharacterLook.player = look
                self?.player.apply(look)
            }),
            ("Выйти в меню", SKColor(hex: 0x555566), { [weak self] in self?.close() })
        ])
    }

    private func openCharacterEditor() {
        let editor = CharacterEditorViewController()
        editor.onDone = { [weak self] look in
            self?.player.apply(look)
        }
        editor.modalPresentationStyle = .fullScreen
        present(editor, animated: true)
    }

    // MARK: - Касания

    private func hudPoint(_ t: UITouch) -> CGPoint {
        let p = t.location(in: view)
        return CGPoint(x: p.x - view.bounds.width / 2, y: view.bounds.height / 2 - p.y)
    }

    func began(_ touches: Set<UITouch>) {
        for t in touches {
            let p = hudPoint(t)
            if hud.handleModalTap(p) { continue }
            if let b = hud.buttons.first(where: { $0.touch == nil && $0.hitTest(p) }) {
                b.touch = t
                b.press()
                continue
            }
            if hud.joystick.touch == nil && p.x < 0 && p.y < hud.size.height * 0.15 {
                hud.joystick.touch = t
                hud.joystick.begin(at: p)
                continue
            }
            if camTouch == nil {
                camTouch = t
                camTouchLast = p
            }
        }
    }

    func moved(_ touches: Set<UITouch>) {
        for t in touches {
            let p = hudPoint(t)
            if t == hud.joystick.touch { hud.joystick.update(to: p) }
            if t == camTouch {
                let dx = Float(p.x - camTouchLast.x)
                let dy = Float(p.y - camTouchLast.y)
                camYaw -= dx * 0.008
                camPitch = (camPitch - dy * 0.005).clamped(0.05, 1.1)
                camTouchLast = p
                camManualTimer = 2.5
            }
        }
    }

    func ended(_ touches: Set<UITouch>) {
        for t in touches {
            if t == hud.joystick.touch { hud.joystick.end(rest: hud.joystickRest) }
            if t == camTouch { camTouch = nil }
            for b in hud.buttons where b.touch == t { b.release() }
        }
    }

    // MARK: - Главный цикл

    @objc private func frame(_ link: CADisplayLink) {
        let now = link.timestamp
        let dt = Float(lastTimestamp == 0 ? 1.0 / 60 : min(now - lastTimestamp, 1.0 / 20))
        lastTimestamp = now
        guard hud.modal == nil else { return }

        if let c = car { drive(c, dt: dt) } else { walk(dt: dt) }
        updateTraffic(dt: dt)
        updateNPCs(dt: dt)
        for a in animals { a.update(dt: dt) }
        for d in dancers { d.animate(dt: dt, speed: 0, airborne: false) }
        updateProps(dt: dt)
        updateCamera(dt: dt)
        updateTime(dt: dt)
        updateQuest(dt: dt)
        updateEvents(dt: dt)
        updateWanted(dt: dt)
        checkSecretsAndCrystals()
        updateHUD()
        SoundEngine.shared.update(dt: Double(dt))
    }

    // MARK: - Пешком

    private func jump() {
        guard car == nil, onGround else { return }
        vy = 6.5
        onGround = false
        SoundEngine.shared.jump()
    }

    private func walk(dt: Float) {
        let v = hud.joystick.vector
        let mag = Float(min(1, hud.joystick.magnitude))
        let running = sprintHeld || mag > 0.95
        let speed: Float = running ? 7.5 : 3.6
        let f = SCNVector3(sin(camYaw), 0, cos(camYaw))
        let r = SCNVector3(-cos(camYaw), 0, sin(camYaw))
        var move = r * Float(v.dx) + f * Float(v.dy)
        if move.flatLength > 0.01 {
            move = move * (1 / move.flatLength) * mag * speed * dt
            playerYaw = atan2(move.x, move.z)
        }
        var p = playerPos + move
        let floorY = groundHeight(at: p)
        vy -= 18 * dt
        p.y += vy * dt
        if p.y <= floorY {
            if !onGround && vy < -4 { SoundEngine.shared.land() }
            p.y = floorY
            vy = 0
            onGround = true
        }
        if indoors == nil { world.resolve(&p, radius: 0.35) } else { clampIndoors(&p) }
        for c in cars where c.node.position.flatDistance(to: p) < c.radius + 0.4 {
            var push = p - c.node.position
            push.y = 0
            let len = max(0.01, push.flatLength)
            p = c.node.position + push * ((c.radius + 0.4) / len)
            p.y = max(p.y, floorY)
        }
        playerPos = p
        player.node.position = p
        let current = player.node.eulerAngles.y
        player.node.eulerAngles.y = current + wrapAngle(playerYaw - current) * min(1, dt * 12)
        let animSpeed: Float = mag < 0.05 ? 0 : (running ? 2 : 1)
        player.animate(dt: dt, speed: animSpeed, airborne: !onGround)
        if onGround && animSpeed > 0 && player.stepTick {
            let surface: Surface = indoors != nil ? .wood : world.district(at: p).surface
            SoundEngine.shared.step(weather == .rain || weather == .storm ? .water : surface)
        }
    }

    /// Высота пола: секретные площадки находятся в воздухе.
    private func groundHeight(at p: SCNVector3) -> Float {
        if p.x < -100 {
            for s in world.secrets where s.destination.flatDistance(to: p) < 40 && s.destination.y > 1 {
                if abs(p.y - s.destination.y) < 6 { return s.destination.y - 0.3 }
            }
        }
        return 0.2
    }

    private func clampIndoors(_ p: inout SCNVector3) {
        guard let place = indoors else { return }
        let c = world.interiorPosition(place)
        p.x = p.x.clamped(c.x - 9.4, c.x + 9.4)
        p.z = p.z.clamped(c.z - 9.4, c.z + 9.4)
    }

    // MARK: - Вождение

    private func drive(_ c: Car3D, dt: Float) {
        let v = hud.joystick.vector
        let throttle = Float(v.dy)
        let steerInput = Float(v.dx)
        c.steer = steerInput
        if throttle > 0.1 {
            c.speed = c.speed.lerpTo(c.maxSpeed * throttle, min(1, dt * 0.9))
        } else if throttle < -0.1 {
            c.speed = c.speed.lerpTo(c.speed > 0.5 ? 0 : -8 * abs(throttle), min(1, dt * 2.2))
        } else {
            c.speed = c.speed.lerpTo(0, min(1, dt * 0.6))
        }
        let grip = min(1, abs(c.speed) / 6)
        c.heading -= steerInput * 1.9 * dt * grip * (c.speed >= 0 ? 1 : -1)
        var p = c.node.position + c.forward * (c.speed * dt)
        if world.resolve(&p, radius: c.radius) {
            if abs(c.speed) > 8 {
                SoundEngine.shared.crash()
                hud.toast(["БАМ!", "Ой, это была стена", "Страховка не покроет"].randomElement() ?? "БАМ!")
            }
            c.speed *= -0.3
        }
        c.node.position = p
        c.sync(dt: dt)
        playerPos = p
        SoundEngine.shared.setMotor(active: true, speed: min(1, abs(c.speed) / c.maxSpeed))
    }

    private func contextAction() {
        if let c = car {
            c.isPlayer = false
            c.isParked = true
            c.speed = 0
            car = nil
            let side = SCNVector3(cos(c.heading), 0, -sin(c.heading))
            playerPos = c.node.position + side * (c.radius + 1)
            playerPos.y = 0.2
            world.resolve(&playerPos, radius: 0.4)
            player.node.position = playerPos
            player.node.isHidden = false
            SoundEngine.shared.setMotor(active: false, speed: 0)
            SoundEngine.shared.door()
            return
        }
        if let door = nearbyDoor() {
            enter(door)
            return
        }
        if indoors != nil {
            exitInterior()
            return
        }
        if let c = cars.filter({ $0.kind != .police && $0.node.position.flatDistance(to: playerPos) < $0.radius + 2.5 })
            .min(by: { $0.node.position.flatDistance(to: playerPos) < $1.node.position.flatDistance(to: playerPos) }) {
            if !c.isParked && c.speed > 2 {
                wanted += 0.8
                hud.say("Водитель: «Эй! Это моя машина!»")
                SoundEngine.shared.voice(pitch: 220, mood: 1)
            }
            c.isPlayer = true
            c.isParked = false
            car = c
            player.node.isHidden = true
            hud.toast("🚗 \(c.title)")
            SoundEngine.shared.door()
            return
        }
        hud.toast("Рядом нет ни машины, ни двери")
    }

    private func honk() {
        SoundEngine.shared.horn()
        for npc in npcs where npc.character.node.position.flatDistance(to: me) < 12 {
            npc.character.scare()
            npc.scaredTimer = 0.6
        }
        if Int.random(in: 0..<3) == 0, let npc = npcs.min(by: { $0.character.node.position.flatDistance(to: me) < $1.character.node.position.flatDistance(to: me) }),
           npc.character.node.position.flatDistance(to: me) < 14 {
            hud.say("\(npc.name): «\(["Да слышу я!", "Не сигналь, тут люди!", "Ну ты и громкий!"].randomElement() ?? "")»")
            SoundEngine.shared.voice(pitch: npc.pitch, mood: 1)
        }
    }

    // MARK: - Интерьеры

    private func nearbyDoor() -> Door? {
        guard indoors == nil, car == nil else { return nil }
        return world.doors.first { $0.position.flatDistance(to: playerPos) < 2.5 }
    }

    private func enter(_ door: Door) {
        returnPoint = playerPos
        indoors = door.place
        playerPos = world.interiorPosition(door.place) + SCNVector3(0, 0.2, 7)
        player.node.position = playerPos
        camYaw = .pi
        SoundEngine.shared.door()
        SoundEngine.shared.setAmbience("indoor", indoor: true)
        SoundEngine.shared.playMusic(.interior)
        hud.banner(door.title, sub: interiorHint(door.place), emoji: "🚪", color: SKColor(hex: 0x7DF2C8))
        if door.place == .shop {
            run(after: 1.2) { [weak self] in
                self?.hud.showModal(title: "Бутик «DRIP»", lines: ["Примерочная: смени причёску, одежду и аксессуары."], buttons: [
                    ("Открыть примерочную", SKColor(hex: 0xFF5FA8), { [weak self] in self?.openCharacterEditor() }),
                    ("Позже", SKColor(hex: 0x555566), {})
                ])
            }
        }
        if door.place == .arcade {
            run(after: 1.2) { [weak self] in
                self?.hud.showModal(title: "Аркада «Пиксель»", lines: ["Здесь запускаются уровни из Креатива и турниры для нескольких игроков."], buttons: [
                    ("Открыть Креатив 2.0", SKColor(hex: 0x4FF0FF), { [weak self] in self?.openCreator() }),
                    ("Позже", SKColor(hex: 0x555566), {})
                ])
            }
        }
        if door.place == .cafe {
            run(after: 1.5) { [weak self] in
                self?.hud.say("Бариста Ника: «Говорят, под портом есть тоннель, где светятся стены…»")
                SoundEngine.shared.voice(pitch: 330)
            }
        }
    }

    private func interiorHint(_ p: Door.Place) -> String {
        switch p {
        case .shop: return "Здесь меняют стиль"
        case .cafe: return "Здесь узнают слухи"
        case .arcade: return "Твои мини-игры и турниры"
        case .secretClub: return "Сюда пускают не всех"
        }
    }

    private func exitInterior() {
        indoors = nil
        playerPos = returnPoint
        player.node.position = playerPos
        SoundEngine.shared.door()
        SoundEngine.shared.setAmbience(world.district(at: playerPos).ambience)
        currentDistrict = nil
    }

    private func openCreator() {
        let vc = CreatorViewController()
        vc.modalPresentationStyle = .fullScreen
        present(vc, animated: true)
    }

    private func run(after delay: Double, _ block: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: block)
    }

    // MARK: - Трафик

    private func updateTraffic(dt: Float) {
        let lane = world.road / 4
        for c in cars where !c.isPlayer {
            if c.kind == .police { drivePolice(c, dt: dt); continue }
            if c === chaseCar { driveFleeing(c, dt: dt); continue }
            if c.isParked {
                c.knock = c.knock * 0.9
                c.node.position = c.node.position + c.knock * dt
                c.sync(dt: dt)
                continue
            }
            let fwd = c.forward
            var blocked = false
            for o in cars where o !== c {
                let rel = o.node.position - c.node.position
                let ahead = rel.x * fwd.x + rel.z * fwd.z
                let side = abs(rel.x * fwd.z - rel.z * fwd.x)
                if ahead > 0 && ahead < c.radius + o.radius + 3 && side < 2 { blocked = true; break }
            }
            let relP = playerPos - c.node.position
            if car == nil && relP.x * fwd.x + relP.z * fwd.z > 0 && relP.flatLength < 6 { blocked = true }
            c.speed = c.speed.lerpTo(blocked ? 0 : c.cruise, min(1, dt * 2))
            let old = c.node.position
            var p = old + fwd * (c.speed * dt)
            for i in 0...world.blocks {
                let cc = world.roadCenter(i)
                let crossed: Bool
                switch c.dir {
                case 0: crossed = old.z < cc && p.z >= cc
                case 2: crossed = old.z > cc && p.z <= cc
                case 1: crossed = old.x < cc && p.x >= cc
                default: crossed = old.x > cc && p.x <= cc
                }
                if crossed && Int.random(in: 0..<100) < 40 {
                    let vertical = c.dir % 2 == 0
                    let roadLine: Float = vertical ? (c.dir == 0 ? p.x + lane : p.x - lane) : (c.dir == 1 ? p.z - lane : p.z + lane)
                    let ix = vertical ? roadLine : cc
                    let iz = vertical ? cc : roadLine
                    let options = (vertical ? [1, 3] : [0, 2]).filter { o in
                        switch o {
                        case 0: return iz < world.mapSize - world.road
                        case 2: return iz > world.road
                        case 1: return ix < world.mapSize - world.road
                        default: return ix > world.road
                        }
                    }
                    if let nd = options.randomElement() {
                        c.dir = nd
                        switch nd {
                        case 0: p = SCNVector3(ix - lane, 0, iz)
                        case 2: p = SCNVector3(ix + lane, 0, iz)
                        case 1: p = SCNVector3(ix, 0, iz + lane)
                        default: p = SCNVector3(ix, 0, iz - lane)
                        }
                        c.heading = heading(for: nd)
                    }
                    break
                }
            }
            let margin = world.road / 2
            if p.x < margin || p.x > world.mapSize - margin || p.z < margin || p.z > world.mapSize - margin {
                c.dir = (c.dir + 2) % 4
                c.heading = heading(for: c.dir)
                p = old
            }
            c.node.position = p
            if c.spin != 0 {
                c.heading += c.spin * dt
                c.spin *= 0.9
                if abs(c.spin) < 0.1 { c.spin = 0; c.heading = heading(for: c.dir) }
            }
            c.sync(dt: dt)

            if let pc = car, pc.node.position.flatDistance(to: c.node.position) < pc.radius + c.radius {
                var push = c.node.position - pc.node.position
                push.y = 0
                c.node.position = pc.node.position + push * ((pc.radius + c.radius + 0.2) / max(0.01, push.flatLength))
                if abs(pc.speed) > 8 {
                    c.spin = Float.rand(-6, 6)
                    wanted += 0.4
                    calmTimer = 0
                    pc.speed *= 0.5
                    SoundEngine.shared.crash()
                    hud.say(["Водитель: «Ты права купил?!»", "Водитель: «Моя новая машина!»", "Водитель: «Я вызываю патруль!»"].randomElement() ?? "")
                }
            }
        }
    }

    private func drivePolice(_ c: Car3D, dt: Float) {
        let target = me
        var to = target - c.node.position
        to.y = 0
        let desired = atan2(to.x, to.z)
        c.heading += wrapAngle(desired - c.heading).clamped(-2.2 * dt, 2.2 * dt)
        let top: Float = 20 + 3 * min(wanted, 3)
        c.speed = c.speed.lerpTo(wanted >= 1 ? top : 0, min(1, dt))
        var p = c.node.position + c.forward * (c.speed * dt)
        if world.resolve(&p, radius: c.radius) { c.speed *= 0.5 }
        c.node.position = p
        c.sync(dt: dt)
        if wanted < 1 && c.node.position.flatDistance(to: target) > 80 {
            c.node.removeFromParentNode()
            cars.removeAll { $0 === c }
        }
    }

    private func driveFleeing(_ c: Car3D, dt: Float) {
        var away = c.node.position - me
        away.y = 0
        let desired = atan2(away.x, away.z) + sin(Float(lastTimestamp)) * 0.6
        c.heading += wrapAngle(desired - c.heading).clamped(-1.8 * dt, 1.8 * dt)
        c.speed = c.speed.lerpTo(22, min(1, dt))
        var p = c.node.position + c.forward * (c.speed * dt)
        if world.resolve(&p, radius: c.radius) {
            c.speed *= 0.4
            c.heading += .pi / 2
        }
        p.x = p.x.clamped(5, world.mapSize - 5)
        p.z = p.z.clamped(5, world.mapSize - 5)
        c.node.position = p
        c.sync(dt: dt)
    }

    // MARK: - Прохожие

    private func updateNPCs(dt: Float) {
        for npc in npcs {
            npc.scaredTimer = max(0, npc.scaredTimer - dt)
            npc.talkCooldown = max(0, npc.talkCooldown - dt)
            if !npc.character.isDancing {
                npc.t += npc.speed * npc.direction * dt * (npc.scaredTimer > 0 ? 2.5 : 1)
            }
            var (pos, yaw) = npc.position()
            npc.dodge = npc.dodge * 0.92
            pos = pos + npc.dodge
            npc.character.node.position = pos
            npc.character.node.eulerAngles.y = yaw
            npc.character.animate(dt: dt, speed: npc.character.isDancing ? 0 : (npc.scaredTimer > 0 ? 2 : 1), airborne: false)

            if let c = car, abs(c.speed) > 6, c.node.position.flatDistance(to: pos) < c.radius + 1.2 {
                var away = pos - c.node.position
                away.y = 0
                npc.dodge = away * (3 / max(0.1, away.flatLength))
                npc.character.scare()
                npc.scaredTimer = 1
                wanted += 0.3
                calmTimer = 0
                SoundEngine.shared.voice(pitch: npc.pitch * 1.3, mood: 1)
                hud.say("\(npc.name): «\(["Эй! Тротуар для людей!", "Осторожнее!", "Ты что творишь?!"].randomElement() ?? "")»")
            }
        }
    }

    private let chatter = [
        "Слышал, в порту видели НЛО. Ну или это был кран.",
        "Говорят, на крыше Башни Гранде есть сад. Но как туда попасть?",
        "Мне кажется, этот город живой. Особенно ночью.",
        "Вчера тут был фестиваль — до сих пор в ушах бас.",
        "Видел фиолетовые кольца? Говорят, это порталы.",
        "Если начнётся гроза — прячься под крышей.",
        "Знаешь Аркаду «Пиксель»? Там можно делать свои игры!",
        "Метеориты падают всё чаще. И оставляют кристаллы…"
    ]

    private func talk() {
        guard let npc = npcs.min(by: { $0.character.node.position.flatDistance(to: playerPos) < $1.character.node.position.flatDistance(to: playerPos) }),
              npc.character.node.position.flatDistance(to: playerPos) < 3.5 else {
            hud.toast("Подойди к человеку поближе")
            return
        }
        npc.character.wave()
        SoundEngine.shared.voice(pitch: npc.pitch)
        if npc.isCelebrity {
            Save.shared.lights += 150
            hud.banner("СЕЛФИ СО ЗВЕЗДОЙ!", sub: "+150 ✨ и \(Int.random(in: 10...99))к лайков", emoji: "🤳", color: SKColor(hex: 0xFFD23C))
            SoundEngine.shared.success()
            npc.isCelebrity = false
            return
        }
        if npc.isQuestGiver && quest == nil {
            offerQuest(from: npc)
            return
        }
        hud.say("\(npc.name): «\(chatter.randomElement() ?? "")»")
    }

    // MARK: - Квесты

    private func offerQuest(from npc: NPC3D) {
        let kinds: [Quest3D.Kind] = [.courier, .chase, .photo, .lost, .race]
        let kind = kinds.randomElement() ?? .courier
        let district = [District.downtown, .docks, .hills, .park, .midtown].randomElement() ?? .downtown
        let title: String
        let text: String
        switch kind {
        case .courier:
            title = "Срочная доставка"
            text = "\(npc.name): «Отвези этот кейс в район \(district.title). Не спрашивай, что внутри.»"
        case .chase:
            title = "Догнать угонщика"
            text = "\(npc.name): «Мою тачку угнали прямо сейчас! Догони и прижми его. Нужна машина.»"
        case .photo:
            title = "Фотоохота"
            let lm = world.landmarks.randomElement()?.0 ?? "Башня Гранде"
            text = "\(npc.name): «Журналу нужен снимок: \(lm). Сделаешь?»"
        case .lost:
            title = "Пропажа"
            text = "\(npc.name): «Я потерял(а) наушники где-то в районе \(district.title). Помоги найти!»"
        case .race:
            title = "Уличный заезд"
            text = "\(npc.name): «Проедешь трассу быстрее моего рекорда — получишь приз. Нужна машина.»"
        }
        hud.showModal(title: title, lines: [text], buttons: [
            ("Берусь", SKColor(hex: 0x2EAA6A), { [weak self] in self?.startQuest(kind, title: title, giver: npc.name, district: district) }),
            ("Отказаться", SKColor(hex: 0x555566), {})
        ])
    }

    private func randomPoint(in district: District) -> SCNVector3 {
        let loops = world.sidewalkLoops.filter {
            world.district(at: SCNVector3(($0.0 + $0.2) / 2, 0, ($0.1 + $0.3) / 2)) == district
        }
        let loop = loops.randomElement() ?? world.sidewalkLoops[0]
        return SCNVector3(Bool.random() ? loop.0 : loop.2, 0, Float.rand(loop.1, loop.3))
    }

    private func startQuest(_ kind: Quest3D.Kind, title: String, giver: String, district: District) {
        clearQuestMarkers()
        var targets: [SCNVector3] = []
        var timer: Float = 90
        var reward = 100
        switch kind {
        case .courier:
            targets = [randomPoint(in: district)]
            timer = max(45, targets[0].flatDistance(to: me) / 5)
            reward = 120
        case .chase:
            guard car != nil else {
                hud.toast("🚗 Сначала сядь в машину")
                return
            }
            let thief = Car3D(kind: .sport, headlight: headlight)
            thief.node.position = me + SCNVector3(20, 0, 20)
            world.resolve(&thief.node.position, radius: 2)
            scene.rootNode.addChildNode(thief.node)
            cars.append(thief)
            chaseCar = thief
            timer = 75
            reward = 200
        case .photo:
            targets = [world.landmarks.randomElement()?.1 ?? SCNVector3(100, 0, 100)]
            timer = 100
            reward = 90
        case .lost:
            targets = [randomPoint(in: district)]
            timer = 120
            reward = 110
        case .race:
            guard car != nil else {
                hud.toast("🚗 Для заезда нужна машина")
                return
            }
            var last = me
            for _ in 0..<6 {
                let i = Int.random(in: 0...world.blocks)
                let j = Int.random(in: 0...world.blocks)
                let p = SCNVector3(world.roadCenter(i), 0, world.roadCenter(j))
                if p.flatDistance(to: last) > 30 { targets.append(p); last = p }
            }
            timer = 80
            reward = 220
        }
        quest = Quest3D(kind: kind, title: title, giver: giver, targets: targets, timer: timer, reward: reward)
        for (i, t) in targets.enumerated() {
            let marker = makeMarker(kind == .lost ? 0x8A5CFF : 0xFF3B6B, icon: kind == .lost ? "🎧" : (kind == .photo ? "📸" : "🏁"))
            marker.position = t
            marker.isHidden = i != 0
            scene.rootNode.addChildNode(marker)
            questMarkers.append(marker)
        }
        hud.banner(title, sub: "Следуй за стрелкой", emoji: "📍", color: SKColor(hex: 0x7DF2C8))
        SoundEngine.shared.click()
    }

    private func makeMarker(_ color: UInt32, icon: String) -> SCNNode {
        let n = SCNNode()
        let beam = Parts.cyl(1.2, 30, Mat.glow(color))
        beam.opacity = 0.25
        beam.position = SCNVector3(0, 15, 0)
        n.addChildNode(beam)
        let ring = SCNTorus(ringRadius: 1.6, pipeRadius: 0.12)
        ring.materials = [Mat.glow(color)]
        let rn = SCNNode(geometry: ring)
        rn.position = SCNVector3(0, 0.3, 0)
        n.addChildNode(rn)
        rn.runAction(.repeatForever(.sequence([.scale(to: 1.2, duration: 0.5), .scale(to: 1, duration: 0.5)])))
        return n
    }

    private func clearQuestMarkers() {
        questMarkers.forEach { $0.removeFromParentNode() }
        questMarkers.removeAll()
    }

    private func updateQuest(dt: Float) {
        questCooldown = max(0, questCooldown - dt)
        guard var q = quest else {
            hud.questLabel.text = ""
            hud.arrow.isHidden = true
            hud.mapTarget.isHidden = true
            return
        }
        q.timer -= dt
        var targetPos: SCNVector3?
        if q.kind == .chase, let thief = chaseCar {
            targetPos = thief.node.position
            if let c = car, c.node.position.flatDistance(to: thief.node.position) < c.radius + thief.radius + 0.5 {
                thief.fleeing = false
                chaseCar = nil
                thief.isParked = true
                thief.speed = 0
                finishQuest(q, bonus: Int(q.timer) * 2)
                return
            }
        } else if q.index < q.targets.count {
            targetPos = q.targets[q.index]
            if let t = targetPos, t.flatDistance(to: me) < (car == nil ? 2.5 : 5) {
                questMarkers[q.index].removeFromParentNode()
                q.index += 1
                SoundEngine.shared.coin()
                if q.kind == .photo { hud.toast("📸 Щёлк! Отличный кадр") }
                if q.index >= q.targets.count {
                    finishQuest(q, bonus: Int(q.timer))
                    return
                }
                questMarkers[q.index].isHidden = false
            }
        }
        if q.timer <= 0 {
            failQuest("Время вышло")
            return
        }
        quest = q
        hud.questLabel.text = "\(q.title)  ⏱ \(Int(q.timer))" + (q.targets.count > 1 ? "  \(q.index)/\(q.targets.count)" : "")
        if let t = targetPos {
            var rel = t - me
            rel.y = 0
            let worldAngle = atan2(rel.x, rel.z)
            let screenAngle = wrapAngle(worldAngle - camYaw)
            hud.arrow.isHidden = rel.flatLength < 8
            hud.arrow.zRotation = CGFloat(screenAngle)
            hud.mapTarget.isHidden = false
            hud.mapTarget.position = hud.mapPoint(x: t.x, z: t.z, mapSize: world.mapSize)
        }
    }

    private func finishQuest(_ q: Quest3D, bonus: Int) {
        let total = q.reward + max(0, bonus)
        Save.shared.lights += total
        quest = nil
        clearQuestMarkers()
        hud.banner("ЗАДАНИЕ ВЫПОЛНЕНО", sub: "\(q.giver) благодарит. +\(total) ✨", emoji: "✅", color: SKColor(hex: 0x2EAA6A))
        SoundEngine.shared.success()
    }

    private func failQuest(_ reason: String) {
        quest = nil
        clearQuestMarkers()
        if let thief = chaseCar {
            thief.node.removeFromParentNode()
            cars.removeAll { $0 === thief }
            chaseCar = nil
        }
        hud.banner("ЗАДАНИЕ ПРОВАЛЕНО", sub: reason, emoji: "❌", color: SKColor(hex: 0xFF3B6B))
        SoundEngine.shared.fail()
    }

    // MARK: - Городские события

    private func updateEvents(dt: Float) {
        if let e = event {
            eventTime -= dt
            if let c = eventCenter {
                hud.mapEvent.isHidden = false
                hud.mapEvent.position = hud.mapPoint(x: c.x, z: c.z, mapSize: world.mapSize)
                if e == .festival || e == .flashMob {
                    if me.flatDistance(to: c) < 30 {
                        SoundEngine.shared.playMusic(.festival)
                        festivalStay += dt
                        if festivalStay > 8 {
                            festivalStay = -999
                            Save.shared.lights += 60
                            hud.banner("ТЫ НА ВЕЧЕРИНКЕ!", sub: "+60 ✨ за участие", emoji: "🎉", color: SKColor(hex: 0xFF5FA8))
                        }
                    }
                }
                if e == .blackout, me.flatDistance(to: c) < 4 {
                    Mat.setNightGlow(1)
                    Save.shared.lights += 120
                    hud.banner("СВЕТ ВЕРНУЛСЯ", sub: "Ты перезапустил генератор. +120 ✨", emoji: "⚡", color: SKColor(hex: 0xFFD23C))
                    SoundEngine.shared.success()
                    endEvent()
                    return
                }
            }
            if eventTime <= 0 { endEvent() }
            return
        }
        hud.mapEvent.isHidden = true
        eventTimer -= dt
        if eventTimer <= 0 {
            eventTimer = Float.rand(70, 120)
            var options = CityEvent3D.allCases
            if Sky.state(at: dayTime).night < 0.3 { options.removeAll { $0 == .blackout } }
            if let e = options.randomElement() { startEvent(e) }
        }
    }

    private func startEvent(_ e: CityEvent3D) {
        event = e
        eventTime = 120
        festivalStay = 0
        let plaza = world.plazas.randomElement() ?? SCNVector3(100, 0, 100)
        switch e {
        case .festival, .flashMob:
            eventCenter = e == .festival ? plaza : (me + SCNVector3(10, 0, 10))
            let center = eventCenter ?? plaza
            let confetti = SCNNode()
            confetti.addParticleSystem(Weather.confetti())
            confetti.position = center + SCNVector3(0, 8, 0)
            scene.rootNode.addChildNode(confetti)
            eventNodes.append(confetti)
            if e == .festival {
                for i in 0..<8 {
                    let a = Float(i) / 8 * 2 * .pi
                    let pole = Parts.cyl(0.08, 5, Mat.color(0x333333))
                    pole.position = center + SCNVector3(cos(a) * 9, 2.5, sin(a) * 9)
                    let bulb = Parts.sphere(0.4, Mat.glow([0xFF4FD8, 0x4FF0FF, 0xFFD23C, 0x7DF2C8][i % 4]))
                    bulb.position = SCNVector3(0, 2.7, 0)
                    pole.addChildNode(bulb)
                    scene.rootNode.addChildNode(pole)
                    eventNodes.append(pole)
                }
                let stage = Parts.box(8, 0.6, 4, Mat.color(0x1A1A2E))
                stage.position = center + SCNVector3(0, 0.3, -6)
                scene.rootNode.addChildNode(stage)
                eventNodes.append(stage)
            }
            for i in 0..<10 {
                let d = Character3D(look: CharacterLook.random(seed: 900 + i))
                d.isDancing = true
                let a = Float(i) / 10 * 2 * .pi
                d.node.position = center + SCNVector3(cos(a) * 5, 0.2, sin(a) * 5)
                d.node.eulerAngles.y = -a - .pi / 2
                scene.rootNode.addChildNode(d.node)
                dancers.append(d)
            }
            hud.banner(e.title, sub: e == .festival ? "Музыка, свет и толпа — точка на карте" : "Толпа танцует прямо рядом с тобой!", emoji: "🎆", color: SKColor(hex: 0xFF5FA8))
        case .meteor:
            let target = randomPoint(in: [District.park, .hills, .docks].randomElement() ?? .park)
            eventCenter = target
            let rock = Parts.sphere(1.5, Mat.glow(0xFF7A2E))
            let fire = SCNParticleSystem()
            fire.birthRate = 300
            fire.particleLifeSpan = 0.8
            fire.particleSize = 0.6
            fire.particleColor = UIColor(rgb: 0xFF7A2E)
            fire.blendMode = .additive
            fire.emitterShape = SCNSphere(radius: 1.2)
            rock.addParticleSystem(fire)
            rock.position = target + SCNVector3(60, 120, -40)
            scene.rootNode.addChildNode(rock)
            SoundEngine.shared.whoosh()
            rock.runAction(.sequence([.move(to: target + SCNVector3(0, 1, 0), duration: 3), .removeFromParentNode()])) { [weak self] in
                DispatchQueue.main.async { self?.meteorImpact(at: target) }
            }
            hud.banner(e.title, sub: "Что-то упало с неба. Найди место падения!", emoji: "☄️", color: SKColor(hex: 0xFF7A2E))
        case .market:
            eventCenter = plaza
            for i in 0..<5 {
                let stall = SCNNode()
                let table = Parts.box(2.4, 1, 1.2, Mat.color(0x8B5A2B))
                table.position = SCNVector3(0, 0.5, 0)
                stall.addChildNode(table)
                let roof = Parts.box(2.8, 0.1, 1.8, Mat.color([0xD8344A, 0x3A8CFF, 0x2EAA6A, 0xF4C430, 0x8A5CFF][i]))
                roof.position = SCNVector3(0, 2.4, 0)
                stall.addChildNode(roof)
                let lamp = Parts.sphere(0.2, Mat.glow(0xFFE6A8))
                lamp.position = SCNVector3(0, 2.2, 0)
                stall.addChildNode(lamp)
                stall.position = plaza + SCNVector3(-8 + Float(i) * 4, 0, 6)
                scene.rootNode.addChildNode(stall)
                eventNodes.append(stall)
            }
            hud.banner(e.title, sub: "Торговцы приехали на площадь. Говорят, там бывают скидки…", emoji: "🏮", color: SKColor(hex: 0xFFB03C))
        case .celebrity:
            let npc = npcs.filter { $0.character.node.position.flatDistance(to: me) < 120 }.randomElement() ?? npcs[0]
            var look = npc.character.look
            look.shirt = 4
            look.hat = 3
            look.accessory = 1
            npc.character.apply(look)
            npc.isCelebrity = true
            eventCenter = npc.character.node.position
            hud.banner(e.title, sub: "Стример Вайб гуляет по городу. Найди и сделай селфи!", emoji: "⭐️", color: SKColor(hex: 0xFFD23C))
        case .storm:
            setWeather(.storm)
            eventCenter = nil
            hud.banner(e.title, sub: "Надвигается гроза. Ищи укрытие или наслаждайся видом.", emoji: "⛈", color: SKColor(hex: 0x8A9AB8))
        case .blackout:
            Mat.setNightGlow(0)
            let gen = randomPoint(in: .downtown)
            eventCenter = gen
            let g = makeMarker(0xFFD23C, icon: "⚡")
            g.position = gen
            scene.rootNode.addChildNode(g)
            eventNodes.append(g)
            hud.banner(e.title, sub: "Даунтаун погас. Найди генератор и включи свет!", emoji: "🔌", color: SKColor(hex: 0xFFD23C))
        }
        SoundEngine.shared.siren()
    }

    private func endEvent() {
        eventNodes.forEach { $0.removeFromParentNode() }
        eventNodes.removeAll()
        dancers.forEach { $0.node.removeFromParentNode() }
        dancers.removeAll()
        if event == .storm { setWeather(.cloudy) }
        event = nil
        eventCenter = nil
        currentDistrict = nil
    }

    private func meteorImpact(at p: SCNVector3) {
        SoundEngine.shared.thunder()
        let crater = Parts.cyl(4, 0.1, Mat.color(0x2A2420))
        crater.position = p + SCNVector3(0, 0.25, 0)
        scene.rootNode.addChildNode(crater)
        let id = Int(Date().timeIntervalSince1970)
        addCrystal(id: id, at: p)
        var saved = UserDefaults.standard.array(forKey: "lumi3.crystals") as? [[Float]] ?? []
        saved.append([Float(id), p.x, p.z, 0])
        UserDefaults.standard.set(saved, forKey: "lumi3.crystals")
        hud.toast("☄️ Метеорит упал! На карте — место падения")
    }

    private func addCrystal(id: Int, at p: SCNVector3) {
        let crystal = Parts.box(0.8, 1.6, 0.8, Mat.glow(0x4FF0FF), chamfer: 0.1)
        crystal.eulerAngles = SCNVector3(0.5, 0, 0.5)
        crystal.position = p + SCNVector3(0, 1.2, 0)
        crystal.runAction(.repeatForever(.rotateBy(x: 0, y: 2, z: 0, duration: 2)))
        scene.rootNode.addChildNode(crystal)
        crystals.append((id, crystal))
    }

    private func loadCrystals() {
        let saved = UserDefaults.standard.array(forKey: "lumi3.crystals") as? [[Float]] ?? []
        for item in saved where item.count >= 4 && item[3] == 0 {
            let p = SCNVector3(item[1], 0, item[2])
            let crater = Parts.cyl(4, 0.1, Mat.color(0x2A2420))
            crater.position = p + SCNVector3(0, 0.25, 0)
            scene.rootNode.addChildNode(crater)
            addCrystal(id: Int(item[0]), at: p)
        }
    }

    private var foundSecrets: Set<Int> {
        get { Set(UserDefaults.standard.array(forKey: "lumi3.secrets") as? [Int] ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: "lumi3.secrets") }
    }

    private func checkSecretsAndCrystals() {
        guard car == nil else { return }
        for s in world.secrets where s.entry.flatDistance(to: playerPos) < 1.5 && indoors == nil && playerPos.y < 2 {
            returnPoint = playerPos + SCNVector3(3, 0, 3)
            playerPos = s.destination
            player.node.position = playerPos
            vy = 0
            SoundEngine.shared.whoosh()
            var found = foundSecrets
            if !found.contains(s.id) {
                found.insert(s.id)
                foundSecrets = found
                Save.shared.lights += 100
                hud.banner("СЕКРЕТНАЯ ЛОКАЦИЯ", sub: "\(s.name) · +100 ✨ · \(found.count)/\(world.secrets.count)", emoji: "🗝", color: SKColor(hex: 0x8A5CFF))
            } else {
                hud.banner(s.name, emoji: "🗝", color: SKColor(hex: 0x8A5CFF))
            }
            run(after: 0.1) { [weak self] in self?.showReturnHint() }
            return
        }
        for (i, c) in crystals.enumerated() where c.1.position.flatDistance(to: playerPos) < 2 {
            c.1.removeFromParentNode()
            crystals.remove(at: i)
            var saved = UserDefaults.standard.array(forKey: "lumi3.crystals") as? [[Float]] ?? []
            for j in saved.indices where Int(saved[j][0]) == c.0 { saved[j][3] = 1 }
            UserDefaults.standard.set(saved, forKey: "lumi3.crystals")
            Save.shared.lights += 200
            hud.banner("КРИСТАЛЛ МЕТЕОРИТА", sub: "+200 ✨", emoji: "💎", color: SKColor(hex: 0x4FF0FF))
            SoundEngine.shared.success()
            break
        }
    }

    private func showReturnHint() {
        hud.toast("Чтобы вернуться в город — нажми ⏸ → или зайди в портал снова")
        let portal = SCNTorus(ringRadius: 1.2, pipeRadius: 0.1)
        portal.materials = [Mat.glow(0x7DF2C8)]
        let n = SCNNode(geometry: portal)
        n.eulerAngles.x = .pi / 2
        n.position = playerPos + SCNVector3(0, 1.2, -4)
        scene.rootNode.addChildNode(n)
        let exitPoint = n.position
        let ret = returnPoint
        returnPortals.append((exitPoint, ret, n))
    }

    private var returnPortals: [(SCNVector3, SCNVector3, SCNNode)] = []

    // MARK: - Разрушаемые объекты

    private func updateProps(dt: Float) {
        for i in returnPortals.indices.reversed() where returnPortals[i].0.flatDistance(to: playerPos) < 1.5 {
            playerPos = returnPortals[i].1
            player.node.position = playerPos
            returnPortals[i].2.removeFromParentNode()
            returnPortals.remove(at: i)
            SoundEngine.shared.whoosh()
        }
        for prop in world.props {
            if prop.broken {
                prop.respawn -= dt
                if prop.respawn <= 0 {
                    prop.broken = false
                    prop.node.position = prop.home
                    prop.node.eulerAngles = SCNVector3Zero
                    prop.node.isHidden = false
                    prop.node.opacity = 1
                }
                continue
            }
            let hitter: (SCNVector3, Float, Float)?
            if let c = car {
                hitter = (c.node.position, c.radius + 0.6, abs(c.speed))
            } else {
                hitter = (playerPos, 0.7, sprintHeld ? 7 : 3.6)
            }
            if let h = hitter, prop.resting, prop.node.position.flatDistance(to: h.0) < h.1, h.2 > 2 {
                var dir = prop.node.position - h.0
                dir.y = 0
                let len = max(0.01, dir.flatLength)
                let power = min(h.2, 25)
                prop.velocity = SCNVector3(dir.x / len * power * 0.8, power * 0.35, dir.z / len * power * 0.8)
                prop.spin = SCNVector3(Float.rand(-8, 8), Float.rand(-8, 8), Float.rand(-8, 8))
                prop.resting = false
                if car != nil && prop.breakable && power > 8 {
                    shatter(prop)
                    continue
                }
                SoundEngine.shared.breakPart()
            }
            if !prop.resting {
                prop.velocity.y -= 18 * dt
                var p = prop.node.position + prop.velocity * dt
                if p.y < prop.home.y {
                    p.y = prop.home.y
                    prop.velocity = SCNVector3(prop.velocity.x * 0.5, -prop.velocity.y * 0.3, prop.velocity.z * 0.5)
                    prop.spin = prop.spin * 0.5
                    if prop.velocity.flatLength < 0.5 && abs(prop.velocity.y) < 0.5 {
                        prop.resting = true
                        prop.velocity = SCNVector3Zero
                    }
                }
                prop.node.position = p
                prop.node.eulerAngles = prop.node.eulerAngles + prop.spin * dt
            }
        }
    }

    private func shatter(_ prop: Prop) {
        prop.broken = true
        prop.respawn = 45
        prop.node.isHidden = true
        SoundEngine.shared.crash()
        let mat = prop.node.geometry?.firstMaterial ?? Mat.color(0xA87A40)
        for _ in 0..<8 {
            let piece = Parts.box(0.3, 0.3, 0.3, mat)
            piece.position = prop.node.position
            scene.rootNode.addChildNode(piece)
            let v = SCNVector3(Float.rand(-6, 6), Float.rand(3, 8), Float.rand(-6, 6))
            piece.runAction(.sequence([
                .group([.move(by: v, duration: 0.7), .rotateBy(x: CGFloat.random(in: -6...6), y: 3, z: 2, duration: 0.7)]),
                .move(by: SCNVector3(v.x * 0.2, -v.y - 0.5, v.z * 0.2), duration: 0.4),
                .wait(duration: 2),
                .fadeOut(duration: 0.5),
                .removeFromParentNode()
            ]))
        }
        if Int.random(in: 0..<3) == 0 {
            Save.shared.lights += 5
            hud.toast("В ящике было 5 ✨")
        }
    }

    // MARK: - Розыск

    private func updateWanted(dt: Float) {
        wanted = min(3.5, wanted)
        let level = Int(wanted)
        hud.wantedLabel.text = level > 0 ? String(repeating: "★", count: level) + String(repeating: "☆", count: max(0, 3 - level)) : ""
        let police = cars.filter { $0.kind == .police }
        while hud.mapPolice.count < police.count {
            let dot = SKShapeNode(circleOfRadius: 3)
            dot.fillColor = SKColor(hex: 0x2E6BFF)
            dot.zPosition = 2
            hud.minimap.addChild(dot)
            hud.mapPolice.append(dot)
        }
        for (i, dot) in hud.mapPolice.enumerated() {
            dot.isHidden = i >= police.count
            if i < police.count {
                dot.position = hud.mapPoint(x: police[i].node.position.x, z: police[i].node.position.z, mapSize: world.mapSize)
            }
        }
        guard level > 0 else { bustTimer = 0; return }
        policeTimer -= dt
        if police.count < level * 2 && policeTimer <= 0 {
            policeTimer = 4
            let cop = Car3D(kind: .police, headlight: headlight)
            let a = Float.rand(0, 6.28)
            var spot = me + SCNVector3(cos(a) * 60, 0, sin(a) * 60)
            spot.x = spot.x.clamped(5, world.mapSize - 5)
            spot.z = spot.z.clamped(5, world.mapSize - 5)
            spot.y = 0
            world.resolve(&spot, radius: 2)
            cop.node.position = spot
            scene.rootNode.addChildNode(cop.node)
            cars.append(cop)
            if police.isEmpty {
                hud.toast("🚨 Патруль выехал. Скройся!")
                SoundEngine.shared.siren()
            }
        }
        let near = police.contains { $0.node.position.flatDistance(to: me) < 45 }
        calmTimer = near ? 0 : calmTimer + dt
        if calmTimer > 8 {
            wanted = max(0, wanted - 1)
            calmTimer = 0
            hud.toast(wanted < 1 ? "😎 Ты оторвался от погони" : "Розыск снижен")
        }
        let catching = police.contains { $0.node.position.flatDistance(to: me) < (car?.radius ?? 0.5) + $0.radius + 0.5 && abs(car?.speed ?? 0) < 6 }
        bustTimer = catching ? bustTimer + dt : max(0, bustTimer - dt)
        if bustTimer > 1.5 {
            bustTimer = 0
            wanted = 0
            let fine = min(Save.shared.lights, 50)
            Save.shared.lights -= fine
            for cop in police {
                cop.node.removeFromParentNode()
            }
            cars.removeAll { $0.kind == .police }
            if let c = car {
                c.isPlayer = false
                c.isParked = true
                c.speed = 0
                car = nil
                player.node.isHidden = false
                playerPos = c.node.position + SCNVector3(3, 0.2, 0)
                world.resolve(&playerPos, radius: 0.4)
                SoundEngine.shared.setMotor(active: false, speed: 0)
            }
            if quest != nil { failQuest("Тебя задержал патруль") }
            hud.banner("ЗАДЕРЖАН", sub: "Штраф −\(fine) ✨. Веди себя тише.", emoji: "🚓", color: SKColor(hex: 0xFF3B6B))
            SoundEngine.shared.fail()
        }
    }

    // MARK: - Камера

    private func updateCamera(dt: Float) {
        camManualTimer = max(0, camManualTimer - dt)
        let target: SCNVector3
        let dist: Float
        if let c = car {
            target = c.node.position + SCNVector3(0, 1.6, 0)
            dist = 10 + min(abs(c.speed), 30) * 0.12
            if camManualTimer <= 0 { camYaw += wrapAngle(c.heading - camYaw) * min(1, dt * 3) }
        } else {
            target = playerPos + SCNVector3(0, 1.6, 0)
            dist = indoors != nil ? 5 : 6.5
            if camManualTimer <= 0 && hud.joystick.magnitude > 0.3 && hud.joystick.vector.dy > -0.3 {
                camYaw += wrapAngle(playerYaw - camYaw) * min(1, dt * 1.2)
            }
        }
        let back = SCNVector3(-sin(camYaw) * cos(camPitch), sin(camPitch), -cos(camYaw) * cos(camPitch))
        var desired = target + back * dist
        desired.y = max(desired.y, target.y - 1 + 0.5)
        camNode.position = camNode.position.lerp(desired, min(1, dt * 8))
        camNode.look(at: target)
        sun.position = target + SCNVector3(0, 40, 0)
        rainNode?.position = target + SCNVector3(0, 18, 0)
    }

    // MARK: - Время и погода

    private func updateTime(dt: Float) {
        dayTime = (dayTime + dt / 480).truncatingRemainder(dividingBy: 1)
        weatherTimer -= dt
        if weatherTimer <= 0 && event != .storm {
            weatherTimer = Float.rand(90, 180)
            let next = [Weather.clear, .clear, .cloudy, .rain, .fog].randomElement() ?? .clear
            setWeather(next)
        }
        if weather == .storm {
            lightning -= dt
            if lightning <= 0 {
                lightning = Float.rand(4, 10)
                ambient.light?.intensity = 3000
                run(after: 0.12) { [weak self] in self?.applySky(force: true) }
                run(after: 0.6) { SoundEngine.shared.thunder() }
            }
        }
        skyTimer -= dt
        if skyTimer <= 0 {
            skyTimer = 0.5
            applySky(force: false)
            updateDistrictAudio()
        }
        if Int.random(in: 0..<240) == 0 {
            let d = world.district(at: me)
            if (d == .park || d == .hills) && Sky.state(at: dayTime).night < 0.5 && weather != .rain && indoors == nil {
                SoundEngine.shared.bird()
            }
        }
    }

    private func applySky(force: Bool) {
        let st = Sky.state(at: dayTime)
        var top = st.top
        var bottom = st.bottom
        var dim: CGFloat = 1
        switch weather {
        case .cloudy: dim = 0.8
        case .rain: dim = 0.6
        case .fog: dim = 0.75
        case .storm: dim = 0.4
        case .clear: dim = 1
        }
        if dim < 1 {
            let grey = UIColor(rgb: 0x5A6070)
            top = top.mixed(with: grey, 1 - dim)
            bottom = bottom.mixed(with: grey, 1 - dim)
        }
        if indoors != nil {
            scene.background.contents = UIColor.black
        } else {
            scene.background.contents = Sky.gradient(top, bottom)
        }
        let angle = (dayTime - 0.25) * 2 * .pi
        sun.eulerAngles = SCNVector3(-max(0.15, sin(angle)) * 1.3 - 0.2, 0.6, 0)
        sun.light?.color = st.sunColor
        sun.light?.intensity = st.sunIntensity * dim
        ambient.light?.intensity = st.ambient * (0.6 + 0.4 * dim) + (indoors != nil ? 400 : 0)
        ambient.light?.color = top.mixed(with: .white, 0.6)
        scene.fogColor = bottom
        scene.fogStartDistance = weather == .fog ? 10 : 110
        scene.fogEndDistance = weather == .fog ? 60 : (weather == .rain || weather == .storm ? 180 : 320)
        let night = st.night
        if event != .blackout { Mat.setNightGlow(night * 1.4) }
        for (i, l) in lampLights.enumerated() {
            l.light?.intensity = night * 900
            let lamps = world.lampPositions.sorted { $0.flatDistance(to: me) < $1.flatDistance(to: me) }
            if i < lamps.count { l.position = lamps[i] }
        }
    }

    private func setWeather(_ w: Weather) {
        weather = w
        rainNode?.removeFromParentNode()
        rainNode = nil
        if w == .rain || w == .storm {
            let n = SCNNode()
            n.addParticleSystem(Weather.rain())
            scene.rootNode.addChildNode(n)
            rainNode = n
        }
        applySky(force: true)
        hud.toast("\(w.icon) Погода: \(w.title)")
        currentDistrict = nil
    }

    private func updateDistrictAudio() {
        if indoors != nil { return }
        let d = world.district(at: me)
        let isFestivalNear = (event == .festival || event == .flashMob) && eventCenter.map { $0.flatDistance(to: me) < 30 } == true
        if d != currentDistrict {
            currentDistrict = d
            hud.districtLabel.text = d.title
            if !isFestivalNear {
                SoundEngine.shared.playMusic(Sky.state(at: dayTime).night > 0.6 ? .night : d.music)
            }
            SoundEngine.shared.setAmbience(weather == .rain || weather == .storm ? "rain" : d.ambience)
        }
        if car == nil { SoundEngine.shared.setMotor(active: false, speed: 0) }
    }

    // MARK: - HUD

    private func updateHUD() {
        hud.moneyLabel.text = "✨ \(Save.shared.lights)"
        let hours = Int(dayTime * 24)
        let minutes = Int((dayTime * 24 - Float(hours)) * 60)
        hud.clockLabel.text = String(format: "%02d:%02d  %@", hours, minutes, weather.icon)
        hud.mapPlayer.position = hud.mapPoint(x: me.x, z: me.z, mapSize: world.mapSize)
        let inCar = car != nil
        buttonsByName["jump"]?.isHidden = inCar
        buttonsByName["sprint"]?.isHidden = inCar
        buttonsByName["horn"]?.isHidden = !inCar
        buttonsByName["talk"]?.isHidden = inCar
        let action = buttonsByName["action"]
        if inCar {
            action?.setIcon("🚶")
            action?.setCaption("Выйти")
        } else if let door = nearbyDoor() {
            action?.setIcon("🚪")
            action?.setCaption(door.title)
        } else if indoors != nil {
            action?.setIcon("🚪")
            action?.setCaption("На улицу")
        } else {
            action?.setIcon("🚗")
            action?.setCaption("Сесть")
        }
        if indoors != nil { hud.districtLabel.text = "В помещении" }
    }
}
