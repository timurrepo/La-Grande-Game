//
//  CityScene.swift
//  НЕОН-СИТИ — открытый город в духе GTA (вид сверху, без насилия).
//  Гуляй, садись в любую машину, катайся по дорогам с трафиком, выполняй миссии
//  (доставка, гонка, такси, зачистка Зевунов, подарки), ищи секретные звёзды
//  и удирай от Скукополиции Графа, если слишком расшалишься.
//

import SpriteKit
import UIKit

// MARK: - Машина

final class Car: SKNode {
    enum Kind { case civil, taxi, sport, police }

    let kind: Kind
    var heading: CGFloat = .pi / 2
    var carSpeed: CGFloat = 0
    var isPlayer = false
    var dir = 0
    var cruise: CGFloat
    var spin: CGFloat = 0
    var knock = CGVector.zero
    private let body = SKNode()
    private var siren: SKSpriteNode?
    var radius: CGFloat { 24 * Layout.scale }

    init(kind: Kind) {
        self.kind = kind
        let s = Layout.scale
        switch kind {
        case .civil: cruise = CGFloat.rand(120, 170) * s
        case .taxi: cruise = 150 * s
        case .sport: cruise = 190 * s
        case .police: cruise = 200 * s
        }
        super.init()
        zPosition = 20
        addChild(body)
        let colors: [UInt32] = [0xFF4F7B, 0x4FB8FF, 0x6BE07A, 0xFFB03C, 0xB57BFF, 0xF4F4F4, 0x3C3C50]
        let color: SKColor
        switch kind {
        case .civil: color = SKColor(hex: colors.randomElement() ?? 0xFF4F7B)
        case .taxi: color = SKColor(hex: 0xFFD23C)
        case .sport: color = SKColor(hex: 0xFF3B2E)
        case .police: color = SKColor(hex: 0x1F2A55)
        }
        let w: CGFloat = 30 * s
        let h: CGFloat = 56 * s
        let shadow = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: 8 * s)
        shadow.fillColor = SKColor(white: 0, alpha: 0.3)
        shadow.lineWidth = 0
        shadow.position = CGPoint(x: 3 * s, y: -3 * s)
        body.addChild(shadow)
        for (x, y) in [(-1.0, 1.0), (1.0, 1.0), (-1.0, -1.0), (1.0, -1.0)] as [(CGFloat, CGFloat)] {
            let wheel = SKSpriteNode(color: SKColor(hex: 0x111111), size: CGSize(width: 6 * s, height: 12 * s))
            wheel.position = CGPoint(x: x * w / 2, y: y * h * 0.3)
            body.addChild(wheel)
        }
        let shell = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: 9 * s)
        shell.fillColor = color
        shell.strokeColor = color.mixed(with: .black, 0.4)
        shell.lineWidth = 2
        body.addChild(shell)
        let glass = SKShapeNode(rectOf: CGSize(width: w * 0.75, height: h * 0.22), cornerRadius: 3 * s)
        glass.fillColor = SKColor(hex: 0x9FDBFF)
        glass.lineWidth = 0
        glass.position = CGPoint(x: 0, y: h * 0.18)
        body.addChild(glass)
        let back = SKShapeNode(rectOf: CGSize(width: w * 0.7, height: h * 0.14), cornerRadius: 3 * s)
        back.fillColor = SKColor(hex: 0x7FB8D8)
        back.lineWidth = 0
        back.position = CGPoint(x: 0, y: -h * 0.27)
        body.addChild(back)
        for x in [-1.0, 1.0] as [CGFloat] {
            let light = SKSpriteNode(color: SKColor(hex: 0xFFF6B0), size: CGSize(width: 6 * s, height: 4 * s))
            light.position = CGPoint(x: x * w * 0.3, y: h / 2 - 2 * s)
            body.addChild(light)
            let tail = SKSpriteNode(color: SKColor(hex: 0xFF3030), size: CGSize(width: 6 * s, height: 3 * s))
            tail.position = CGPoint(x: x * w * 0.3, y: -h / 2 + 2 * s)
            body.addChild(tail)
        }
        switch kind {
        case .taxi:
            let sign = SKLabelNode.make("TAXI", size: 9 * s, color: .black, font: Fonts.main)
            sign.position = CGPoint(x: 0, y: -2 * s)
            body.addChild(sign)
        case .sport:
            let stripe = SKSpriteNode(color: .white, size: CGSize(width: 5 * s, height: h * 0.9))
            stripe.alpha = 0.8
            body.addChild(stripe)
        case .police:
            let bar = SKSpriteNode(color: SKColor(hex: 0xFF2E4D), size: CGSize(width: w * 0.7, height: 5 * s))
            bar.position = CGPoint(x: 0, y: -2 * s)
            body.addChild(bar)
            bar.run(.repeatForever(.sequence([.colorize(with: SKColor(hex: 0x2E6BFF), colorBlendFactor: 1, duration: 0.2),
                                              .colorize(with: SKColor(hex: 0xFF2E4D), colorBlendFactor: 1, duration: 0.2)])))
            let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 90 * s, height: 90 * s))
            glow.blendMode = .add
            glow.alpha = 0.5
            body.addChild(glow)
            glow.run(.repeatForever(.sequence([.colorize(with: SKColor(hex: 0x2E6BFF), colorBlendFactor: 1, duration: 0.2),
                                               .colorize(with: SKColor(hex: 0xFF2E4D), colorBlendFactor: 1, duration: 0.2)])))
            siren = glow
        case .civil:
            break
        }
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func syncRotation() {
        zRotation = heading - .pi / 2
    }
}

// MARK: - Сцена города

final class CityScene: ModeScene {
    private enum MissionKind { case delivery, race, taxi, hunt, gifts }

    private struct MissionGiver {
        let kind: MissionKind
        let node: SKNode
        let emoji: String
        let title: String
        let text: String
    }

    // Карта
    private let blocks = 6
    private var blockSize: CGFloat { 460 * Layout.scale }
    private var roadWidth: CGFloat { 120 * Layout.scale }
    private var pitch: CGFloat { blockSize + roadWidth }
    private var mapSize: CGFloat { CGFloat(blocks) * pitch + roadWidth }
    private var obstacles: [CGRect] = []
    private var plazas: [CGPoint] = []
    private var sidewalkSpots: [CGPoint] = []
    private let world = SKNode()

    // Игрок
    private let lumi = Lumi()
    private var playerCar: Car?
    private var onFoot: Bool { playerCar == nil }
    private var nitroTimer: TimeInterval = 0
    private var nitroCooldown: TimeInterval = 0

    // Мир
    private var cars: [Car] = []
    private var pedestrians: [(node: SKLabelNode, dir: CGPoint, timer: TimeInterval)] = []
    private var sparks: [SKNode] = []
    private var secretStars: [(id: Int, node: SKNode)] = []
    private var givers: [MissionGiver] = []

    // Розыск
    private var wanted: CGFloat = 0
    private var calmTimer: TimeInterval = 0
    private var bustTimer: TimeInterval = 0
    private var policeSpawnTimer: TimeInterval = 0

    // Миссия
    private var mission: MissionKind?
    private var missionTimer: TimeInterval = 0
    private var targets: [SKNode] = []
    private var targetIndex = 0
    private var missionStage = 0
    private var missionReward = 0
    private var missionTitle = ""

    // HUD
    private var actionButton: ActionButton!
    private var nitroButton: ActionButton!
    private var hornButton: ActionButton!
    private let wantedLabel = SKLabelNode.make("", size: 22, color: Palette.sun, font: Fonts.main)
    private let missionLabel = SKLabelNode.make("", size: 15, color: .white, font: Fonts.main)
    private let sparksLabel = SKLabelNode.make("", size: 17, color: .white, font: Fonts.main)
    private let minimap = SKNode()
    private var minimapDots: [String: SKShapeNode] = [:]
    private var policeDots: [SKShapeNode] = []
    private let arrow = SKShapeNode()
    private let nightOverlay = SKSpriteNode(color: SKColor(hex: 0x0A0830), size: .zero)
    private var dayTime: CGFloat = 0.25
    private var radioTimer: TimeInterval = 25
    private var sessionSparks = 0
    private var foundKey = "lumi2.city.stars"

    // MARK: - Подготовка

    override func setup() {
        backgroundColor = SKColor(hex: 0x3C6E47)
        addChild(world)
        buildCity()

        lumi.applyCurrentLook(trailTarget: world)
        lumi.setScale(Layout.scale * 0.95)
        lumi.zPosition = 30
        lumi.position = CGPoint(x: roadWidth / 2 + pitch * 3, y: roadWidth + 40 * s)
        world.addChild(lumi)

        for _ in 0..<22 { spawnTrafficCar(anywhere: true) }
        for i in 0..<3 {
            let parked = Car(kind: i == 0 ? .sport : .civil)
            parked.position = lumi.position + CGPoint(x: CGFloat(i - 1) * 70 * s + 60 * s, y: 30 * s)
            parked.heading = .pi / 2
            parked.syncRotation()
            parked.cruise = 0
            world.addChild(parked)
            cars.append(parked)
        }
        spawnPedestrians()
        spawnSparks()
        spawnSecretStars()
        spawnGivers()
        buildHUD()
        cam.position = lumi.position

        nightOverlay.zPosition = Z.hud - 5
        nightOverlay.alpha = 0
        cam.addChild(nightOverlay)
        layoutHUD()
        banner("НЕОН-СИТИ", sub: "Гуляй, садись в машины, бери миссии у жителей с «!»", emoji: "🏙", color: Palette.sky)
    }

    private func roadX(_ i: Int) -> CGFloat { CGFloat(i) * pitch + roadWidth / 2 }

    private func buildCity() {
        var rng = SeededRandom(seed: 20261129)
        let ground = SKSpriteNode(color: SKColor(hex: 0x4E8A5A), size: CGSize(width: mapSize, height: mapSize))
        ground.anchorPoint = .zero
        ground.zPosition = -10
        world.addChild(ground)

        // Дороги
        for i in 0...blocks {
            let c = roadX(i)
            let v = SKSpriteNode(color: SKColor(hex: 0x3A3A48), size: CGSize(width: roadWidth, height: mapSize))
            v.position = CGPoint(x: c, y: mapSize / 2)
            v.zPosition = -8
            world.addChild(v)
            let hRoad = SKSpriteNode(color: SKColor(hex: 0x3A3A48), size: CGSize(width: mapSize, height: roadWidth))
            hRoad.position = CGPoint(x: mapSize / 2, y: c)
            hRoad.zPosition = -8
            world.addChild(hRoad)
            for vertical in [true, false] {
                let path = CGMutablePath()
                if vertical {
                    path.move(to: CGPoint(x: c, y: 0))
                    path.addLine(to: CGPoint(x: c, y: mapSize))
                } else {
                    path.move(to: CGPoint(x: 0, y: c))
                    path.addLine(to: CGPoint(x: mapSize, y: c))
                }
                let dashed = path.copy(dashingWithPhase: 0, lengths: [26 * s, 22 * s])
                let line = SKShapeNode(path: dashed)
                line.strokeColor = SKColor(hex: 0xFFE27A, alpha: 0.8)
                line.lineWidth = 4 * s
                line.zPosition = -7
                world.addChild(line)
            }
        }

        // Кварталы
        let signs = ["🏢", "🏬", "🏪", "🏫", "🏥", "🏦", "🍕", "🎮", "🍔", "🎬", "💈", "🏨", "🍦", "📚"]
        let roofs: [UInt32] = [0x5B4BC4, 0xC44B8A, 0x4B9AC4, 0xC4884B, 0x4BC48A, 0x8A4BC4, 0x2E3550, 0xC44B4B]
        for bx in 0..<blocks {
            for by in 0..<blocks {
                let origin = CGPoint(x: CGFloat(bx) * pitch + roadWidth, y: CGFloat(by) * pitch + roadWidth)
                let rect = CGRect(origin: origin, size: CGSize(width: blockSize, height: blockSize))
                let walk = SKSpriteNode(color: SKColor(hex: 0xB8B4C8), size: rect.size)
                walk.anchorPoint = .zero
                walk.position = origin
                walk.zPosition = -9
                world.addChild(walk)
                let pad: CGFloat = 22 * s
                sidewalkSpots.append(CGPoint(x: rect.minX + pad / 2, y: rect.midY))
                sidewalkSpots.append(CGPoint(x: rect.maxX - pad / 2, y: rect.midY))
                sidewalkSpots.append(CGPoint(x: rect.midX, y: rect.minY + pad / 2))
                sidewalkSpots.append(CGPoint(x: rect.midX, y: rect.maxY - pad / 2))
                let inner = rect.insetBy(dx: pad, dy: pad)
                let roll = rng.next() % 100
                if roll < 60 {
                    // Здания
                    let splitX = rng.next() % 2 == 0
                    let parts = 1 + Int(rng.next() % 2)
                    for p in 0..<(parts + 1) {
                        let frac = 1 / CGFloat(parts + 1)
                        var r = inner
                        if splitX {
                            r = CGRect(x: inner.minX + inner.width * frac * CGFloat(p), y: inner.minY,
                                       width: inner.width * frac, height: inner.height)
                        } else {
                            r = CGRect(x: inner.minX, y: inner.minY + inner.height * frac * CGFloat(p),
                                       width: inner.width, height: inner.height * frac)
                        }
                        r = r.insetBy(dx: 8 * s, dy: 8 * s)
                        addBuilding(r, color: SKColor(hex: roofs[Int(rng.next() % UInt64(roofs.count))]),
                                    sign: signs[Int(rng.next() % UInt64(signs.count))])
                    }
                } else if roll < 85 {
                    // Парк
                    let grass = SKShapeNode(rect: inner, cornerRadius: 30 * s)
                    grass.fillColor = SKColor(hex: 0x5FBF6A)
                    grass.strokeColor = SKColor(hex: 0x3F9F4A)
                    grass.lineWidth = 4
                    grass.zPosition = -6
                    world.addChild(grass)
                    let pond = SKShapeNode(ellipseOf: CGSize(width: inner.width * 0.4, height: inner.height * 0.3))
                    pond.fillColor = SKColor(hex: 0x4FB8FF)
                    pond.strokeColor = SKColor(hex: 0x2E8AD8)
                    pond.lineWidth = 3
                    pond.position = CGPoint(x: inner.midX, y: inner.midY)
                    pond.zPosition = -5
                    world.addChild(pond)
                    for _ in 0..<8 {
                        let tree = SKLabelNode.emoji(["🌳", "🌲", "🌸", "🌴"][Int(rng.next() % 4)], size: 40 * s)
                        let ax = inner.minX + CGFloat(rng.next() % 100) / 100 * inner.width
                        let ay = inner.minY + CGFloat(rng.next() % 100) / 100 * inner.height
                        let p = CGPoint(x: ax, y: ay)
                        if p.distance(to: pond.position) < inner.width * 0.25 { continue }
                        tree.position = p
                        tree.zPosition = 25
                        world.addChild(tree)
                    }
                } else {
                    // Площадь с фонтаном
                    let plaza = SKShapeNode(rect: inner, cornerRadius: 20 * s)
                    plaza.fillColor = SKColor(hex: 0xE2D8C8)
                    plaza.strokeColor = SKColor(hex: 0xC8B8A0)
                    plaza.lineWidth = 4
                    plaza.zPosition = -6
                    world.addChild(plaza)
                    let fountain = SKLabelNode.emoji("⛲", size: 70 * s)
                    fountain.position = CGPoint(x: inner.midX, y: inner.midY)
                    fountain.zPosition = 25
                    world.addChild(fountain)
                    obstacles.append(CGRect(x: inner.midX - 30 * s, y: inner.midY - 30 * s, width: 60 * s, height: 60 * s))
                    plazas.append(CGPoint(x: inner.midX, y: inner.midY - 90 * s))
                }
            }
        }
        // Граница карты
        let t: CGFloat = 200
        obstacles.append(CGRect(x: -t, y: -t, width: t, height: mapSize + 2 * t))
        obstacles.append(CGRect(x: mapSize, y: -t, width: t, height: mapSize + 2 * t))
        obstacles.append(CGRect(x: -t, y: -t, width: mapSize + 2 * t, height: t))
        obstacles.append(CGRect(x: -t, y: mapSize, width: mapSize + 2 * t, height: t))
    }

    private func addBuilding(_ r: CGRect, color: SKColor, sign: String) {
        let shadow = SKShapeNode(rect: r.offsetBy(dx: 8 * s, dy: -8 * s), cornerRadius: 10 * s)
        shadow.fillColor = SKColor(white: 0, alpha: 0.3)
        shadow.lineWidth = 0
        shadow.zPosition = -4
        world.addChild(shadow)
        let roof = SKShapeNode(rect: r, cornerRadius: 10 * s)
        roof.fillColor = color
        roof.strokeColor = color.mixed(with: .white, 0.4)
        roof.lineWidth = 4
        roof.zPosition = 24
        world.addChild(roof)
        let inner = SKShapeNode(rect: r.insetBy(dx: 14 * s, dy: 14 * s), cornerRadius: 6 * s)
        inner.fillColor = color.mixed(with: .black, 0.2)
        inner.lineWidth = 0
        inner.zPosition = 24.5
        world.addChild(inner)
        let label = SKLabelNode.emoji(sign, size: min(60 * s, min(r.width, r.height) * 0.5))
        label.position = CGPoint(x: r.midX, y: r.midY)
        label.zPosition = 25
        world.addChild(label)
        obstacles.append(r)
    }

    // MARK: - Население

    private func randomRoadPoint() -> (CGPoint, Int) {
        let vertical = Bool.random()
        let line = Int.random(in: 0...blocks)
        let along = CGFloat.rand(roadWidth, mapSize - roadWidth)
        let dir = vertical ? (Bool.random() ? 0 : 2) : (Bool.random() ? 1 : 3)
        let c = roadX(line)
        let lane = roadWidth / 4
        switch dir {
        case 0: return (CGPoint(x: c + lane, y: along), dir)
        case 2: return (CGPoint(x: c - lane, y: along), dir)
        case 1: return (CGPoint(x: along, y: c - lane), dir)
        default: return (CGPoint(x: along, y: c + lane), dir)
        }
    }

    private func spawnTrafficCar(anywhere: Bool) {
        let kinds: [Car.Kind] = [.civil, .civil, .civil, .taxi, .sport]
        let car = Car(kind: kinds.randomElement() ?? .civil)
        var (p, d) = randomRoadPoint()
        if !anywhere {
            for _ in 0..<10 where p.distance(to: lumi.position) < size.width * 0.8 {
                (p, d) = randomRoadPoint()
            }
        }
        car.position = p
        car.dir = d
        car.heading = headingFor(d)
        car.carSpeed = car.cruise
        car.syncRotation()
        world.addChild(car)
        cars.append(car)
    }

    private func headingFor(_ dir: Int) -> CGFloat {
        switch dir {
        case 0: return .pi / 2
        case 1: return 0
        case 2: return -.pi / 2
        default: return .pi
        }
    }

    private func spawnPedestrians() {
        let people = ["🧑", "👧", "👦", "👩", "👨", "🧒", "👵", "🧑‍🎤", "🐕", "🐈"]
        for _ in 0..<26 {
            guard let spot = sidewalkSpots.randomElement() else { continue }
            let p = SKLabelNode.emoji(people.randomElement() ?? "🧑", size: 26 * s)
            p.position = spot + CGPoint(x: CGFloat.rand(-150, 150) * s, y: CGFloat.rand(-150, 150) * s)
            p.zPosition = 22
            world.addChild(p)
            let angle = CGFloat.rand(0, 2 * .pi)
            pedestrians.append((node: p, dir: CGPoint(x: cos(angle), y: sin(angle)), timer: Double.rand(1, 4)))
        }
    }

    private func spawnSparks() {
        for _ in 0..<60 { spawnSpark() }
    }

    private func spawnSpark() {
        let (p, _) = randomRoadPoint()
        let node = SKNode()
        let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 40 * s, height: 40 * s))
        glow.color = Palette.sun
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        node.addChild(glow)
        let star = SKShapeNode(path: Shapes.star(points: 4, outer: 9 * s, inner: 3.5 * s))
        star.fillColor = .white
        star.strokeColor = Palette.sun
        node.addChild(star)
        star.run(.repeatForever(.rotate(byAngle: .pi, duration: 1.2)))
        node.position = p
        node.zPosition = 15
        world.addChild(node)
        sparks.append(node)
    }

    private var foundStars: Set<Int> {
        get { Set(UserDefaults.standard.array(forKey: foundKey) as? [Int] ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: foundKey) }
    }

    private func spawnSecretStars() {
        var rng = SeededRandom(seed: 777)
        let found = foundStars
        for id in 0..<12 {
            let spot = sidewalkSpots[Int(rng.next() % UInt64(sidewalkSpots.count))]
            guard !found.contains(id) else { continue }
            let node = SKNode()
            let glow = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 80 * s, height: 80 * s))
            glow.color = Palette.pink
            glow.colorBlendFactor = 1
            glow.blendMode = .add
            node.addChild(glow)
            node.addChild(SKLabelNode.emoji("🌟", size: 30 * s))
            node.position = spot
            node.zPosition = 26
            node.run(.repeatForever(.sequence([.scale(to: 1.2, duration: 0.5), .scale(to: 1, duration: 0.5)])))
            world.addChild(node)
            secretStars.append((id, node))
        }
    }

    private func spawnGivers() {
        let list: [(MissionKind, String, String, String)] = [
            (.delivery, "📦", "Срочная посылка", "Бипу прислали посылку. Забери и привези вовремя!"),
            (.race, "🦊", "Гонка с Лисом", "Лис Финт вызывает на гонку! Нужна машина. Проедь все флажки."),
            (.taxi, "🚕", "Таксист Люми", "Пассажир спешит. Нужна машина. Довези его быстро!"),
            (.hunt, "😴", "Зачистка района", "Зевуны усыпляют прохожих. Разгони их всех!"),
            (.gifts, "🎁", "Подарки по городу", "Граф раскидал украденные подарки. Собери их!")
        ]
        var spots = plazas + sidewalkSpots.shuffled()
        for item in list {
            guard !spots.isEmpty else { break }
            let p = spots.removeFirst()
            let node = SKNode()
            node.position = p
            node.zPosition = 27
            let ring = SKShapeNode(circleOfRadius: 34 * s)
            ring.fillColor = Palette.mint.withAlpha(0.25)
            ring.strokeColor = Palette.mint
            ring.lineWidth = 4
            node.addChild(ring)
            ring.run(.repeatForever(.sequence([.scale(to: 1.15, duration: 0.5), .scale(to: 1, duration: 0.5)])))
            node.addChild(SKLabelNode.emoji(item.1, size: 34 * s))
            let mark = SKLabelNode.make("!", size: 30 * s, color: Palette.sun, font: Fonts.main)
            mark.position = CGPoint(x: 0, y: 46 * s)
            node.addChild(mark)
            mark.run(.repeatForever(.sequence([.moveBy(x: 0, y: 8 * s, duration: 0.4), .moveBy(x: 0, y: -8 * s, duration: 0.4)])))
            world.addChild(node)
            givers.append(MissionGiver(kind: item.0, node: node, emoji: item.1, title: item.2, text: item.3))
        }
    }

    // MARK: - HUD

    private func buildHUD() {
        actionButton = ActionButton(icon: "🚗", caption: "Сесть", diameter: 84, color: Palette.sky)
        actionButton.onPress = { [weak self] in self?.enterOrExit() }
        addAction(actionButton)
        nitroButton = ActionButton(icon: "🔥", caption: "Нитро", diameter: 64, color: Palette.berry)
        nitroButton.onPress = { [weak self] in self?.nitro() }
        addAction(nitroButton)
        hornButton = ActionButton(icon: "📯", caption: "Гудок", diameter: 52, color: Palette.peach)
        hornButton.onPress = { [weak self] in self?.horn() }
        addAction(hornButton)

        wantedLabel.fontSize = 24 * s
        missionLabel.fontSize = 15 * s
        sparksLabel.fontSize = 17 * s
        for l in [wantedLabel, missionLabel, sparksLabel] { hud.addChild(l) }

        // Мини-карта
        let side = 120 * s
        let bg = SKShapeNode(rectOf: CGSize(width: side, height: side), cornerRadius: 12 * s)
        bg.fillColor = SKColor(white: 0, alpha: 0.55)
        bg.strokeColor = SKColor(white: 1, alpha: 0.5)
        bg.lineWidth = 2
        minimap.addChild(bg)
        let k = side / mapSize
        for i in 0...blocks {
            let c = roadX(i) * k - side / 2
            let v = SKSpriteNode(color: SKColor(white: 1, alpha: 0.35), size: CGSize(width: 2, height: side))
            v.position = CGPoint(x: c, y: 0)
            minimap.addChild(v)
            let h = SKSpriteNode(color: SKColor(white: 1, alpha: 0.35), size: CGSize(width: side, height: 2))
            h.position = CGPoint(x: 0, y: c)
            minimap.addChild(h)
        }
        for (name, color, r) in [("player", Palette.sun, 4.0), ("target", Palette.berry, 4.0)] as [(String, SKColor, CGFloat)] {
            let dot = SKShapeNode(circleOfRadius: r * s)
            dot.fillColor = color
            dot.strokeColor = .white
            dot.lineWidth = 1
            dot.zPosition = 2
            minimap.addChild(dot)
            minimapDots[name] = dot
        }
        for g in givers {
            let dot = SKShapeNode(circleOfRadius: 3 * s)
            dot.fillColor = Palette.mint
            dot.lineWidth = 0
            dot.position = CGPoint(x: g.node.position.x * k - side / 2, y: g.node.position.y * k - side / 2)
            minimap.addChild(dot)
        }
        hud.addChild(minimap)

        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 14 * s))
        path.addLine(to: CGPoint(x: -9 * s, y: -6 * s))
        path.addLine(to: CGPoint(x: 9 * s, y: -6 * s))
        path.closeSubpath()
        arrow.path = path
        arrow.fillColor = Palette.berry
        arrow.strokeColor = .white
        arrow.lineWidth = 2
        arrow.zPosition = 40
        arrow.isHidden = true
        world.addChild(arrow)
    }

    override func layoutHUD() {
        let w = size.width / 2
        let h = size.height / 2
        let top = h - max(insets.top, 16) - 34 * s
        let bottom = -h + max(insets.bottom, 10)
        actionButton?.position = CGPoint(x: w - insets.right - 70 * s, y: bottom + 90 * s)
        nitroButton?.position = CGPoint(x: w - insets.right - 165 * s, y: bottom + 60 * s)
        hornButton?.position = CGPoint(x: w - insets.right - 150 * s, y: bottom + 150 * s)
        minimap.position = CGPoint(x: w - insets.right - 74 * s, y: top - 46 * s)
        wantedLabel.position = CGPoint(x: 0, y: top)
        sparksLabel.position = CGPoint(x: -w + insets.left + 140 * s, y: top)
        missionLabel.position = CGPoint(x: 0, y: top - 34 * s)
        nightOverlay.size = CGSize(width: size.width * 1.3, height: size.height * 1.3)
    }

    // MARK: - Действия игрока

    private func enterOrExit() {
        if let car = playerCar {
            car.isPlayer = false
            car.cruise = 0
            car.carSpeed = 0
            playerCar = nil
            lumi.isHidden = false
            let side = CGPoint(x: cos(car.heading + .pi / 2), y: sin(car.heading + .pi / 2))
            lumi.position = car.position + side * (46 * s)
            resolveObstacles(&lumi.position, radius: 14 * s)
            return
        }
        guard let car = nearestCar(maxDistance: 80 * s) else {
            toast("Подойди к машине поближе")
            return
        }
        if car.kind == .police {
            toast("🚓 Полицейскую машину угнать не выйдет!")
            return
        }
        if car.cruise > 0 && car.carSpeed > 40 * s {
            wanted += 0.6
            toast("😱 Водитель: «Эй, это моя машина!»")
        }
        car.isPlayer = true
        playerCar = car
        lumi.isHidden = true
        Haptics.bump()
    }

    private func nearestCar(maxDistance: CGFloat) -> Car? {
        cars.filter { !$0.isPlayer && $0.position.distance(to: lumi.position) < maxDistance }
            .min { $0.position.distance(to: lumi.position) < $1.position.distance(to: lumi.position) }
    }

    private func nitro() {
        guard playerCar != nil else {
            toast("Нитро работает только в машине")
            return
        }
        guard nitroCooldown <= 0 else { return }
        nitroTimer = 2
        nitroCooldown = 6
        Haptics.light()
    }

    private func horn() {
        let origin = playerCar?.position ?? lumi.position
        world.addChild(FX.ring(at: origin, color: Palette.sun, radius: 140 * s))
        for i in pedestrians.indices where pedestrians[i].node.position.distance(to: origin) < 160 * s {
            let p = pedestrians[i].node
            p.run(.sequence([.moveBy(x: 0, y: 20 * s, duration: 0.1), .moveBy(x: 0, y: -20 * s, duration: 0.1)]))
            let dir = (p.position - origin).normalized
            pedestrians[i].dir = dir
        }
        Haptics.tap()
    }

    // MARK: - Цикл

    override func tick(dt: TimeInterval) {
        let d = CGFloat(dt)
        nitroTimer = max(0, nitroTimer - dt)
        nitroCooldown = max(0, nitroCooldown - dt)

        if let car = playerCar {
            drivePlayer(car, dt: dt)
            lumi.position = car.position
        } else {
            walk(dt: dt)
        }
        updateTraffic(dt: dt)
        updatePedestrians(dt: dt)
        updatePickups()
        updateWanted(dt: dt)
        updateMission(dt: dt)
        updateGivers()
        lumi.update(dt: dt, tilt: 0, rainbowMode: false)

        // Камера
        let focus = playerCar?.position ?? lumi.position
        var look = focus
        if let car = playerCar {
            look = focus + CGPoint(x: cos(car.heading), y: sin(car.heading)) * (car.carSpeed * 0.35)
        }
        cam.position = cam.position.lerp(to: look, min(1, d * 5))
        let zoom = 1 + ((playerCar?.carSpeed ?? 0) / (520 * s)).clamped(0, 1) * 0.35
        cam.setScale(cam.xScale.lerp(to: zoom, min(1, d * 2)))
        hud.setScale(1 / cam.xScale)

        // День и ночь (цикл 5 минут)
        dayTime = (dayTime + d / 300).truncatingRemainder(dividingBy: 1)
        let night = (0.5 - 0.5 * cos(dayTime * 2 * .pi))
        nightOverlay.alpha = ((night - 0.5) / 0.4).clamped(0, 1) * 0.5

        // Радио
        radioTimer -= dt
        if radioTimer <= 0 {
            radioTimer = Double.rand(35, 55)
            let lines = [
                "📻 Бип FM: «Пробки на Облачном шоссе. Шутка, у нас нет пробок»",
                "📻 Бип FM: «Граф Скукотень объявил вторник самым скучным днём»",
                "📻 Бип FM: «Погода: солнечно, местами Зевуны»",
                "📻 Бип FM: «Найдено 12 секретных звёзд. Или нет. Ищите!»",
                "📻 Бип FM: «Совет дня: не врезайтесь в полицию. Это всё»",
                "📻 Бип FM: «Сейчас играет: “Неоновый вальс” в исполнении тостера»"
            ]
            toast(lines.randomElement() ?? "")
        }

        sparksLabel.text = "✨ \(Save.shared.lights)"
        refreshActionButton()
        updateMinimap()
    }

    private func walk(dt: TimeInterval) {
        let v = joystick.vector
        var p = lumi.position
        p.x += v.dx * 240 * s * CGFloat(dt)
        p.y += v.dy * 240 * s * CGFloat(dt)
        resolveObstacles(&p, radius: 14 * s)
        for car in cars where car.position.distance(to: p) < car.radius + 14 * s {
            let push = (p - car.position).normalized
            p = car.position + push * (car.radius + 14 * s)
        }
        lumi.position = p
    }

    private func drivePlayer(_ car: Car, dt: TimeInterval) {
        let d = CGFloat(dt)
        let v = joystick.vector
        let mag = joystick.magnitude
        let maxSpeed: CGFloat = (nitroTimer > 0 ? 780 : 520) * s
        if mag > 0.2 {
            let targetAngle = atan2(v.dy, v.dx)
            var diff = targetAngle - car.heading
            while diff > .pi { diff -= 2 * .pi }
            while diff < -.pi { diff += 2 * .pi }
            let turnRate: CGFloat = 3.2 * (0.4 + 0.6 * min(1, car.carSpeed / (200 * s)))
            car.heading += diff.clamped(-turnRate * d, turnRate * d)
            car.carSpeed = car.carSpeed.lerp(to: maxSpeed * mag, min(1, d * 1.6))
        } else {
            car.carSpeed = car.carSpeed.lerp(to: 0, min(1, d * 2.2))
        }
        if nitroTimer > 0 {
            car.carSpeed = max(car.carSpeed, maxSpeed * 0.9)
            if Int.random(in: 0..<3) == 0 {
                let back = car.position - CGPoint(x: cos(car.heading), y: sin(car.heading)) * (30 * s)
                world.addChild(FX.burst(at: back, color: SKColor(hex: 0xFF7A2E), count: 4, power: 0.5))
            }
        }
        var p = car.position + CGPoint(x: cos(car.heading), y: sin(car.heading)) * (car.carSpeed * d)
        if resolveObstacles(&p, radius: car.radius) {
            if car.carSpeed > 200 * s {
                Haptics.bump()
                world.addChild(Popups.floating("БУМ!", at: p, color: Palette.peach, size: 16))
            }
            car.carSpeed *= -0.25
        }
        car.position = p
        car.syncRotation()
    }

    /// Выталкивает точку из зданий. Возвращает true, если было столкновение.
    @discardableResult
    private func resolveObstacles(_ p: inout CGPoint, radius r: CGFloat) -> Bool {
        var hit = false
        for rect in obstacles {
            let cx = p.x.clamped(rect.minX, rect.maxX)
            let cy = p.y.clamped(rect.minY, rect.maxY)
            let dx = p.x - cx
            let dy = p.y - cy
            let dist2 = dx * dx + dy * dy
            if dist2 < r * r {
                hit = true
                if dist2 < 0.0001 {
                    // Центр внутри прямоугольника — выталкиваем к ближайшей стороне
                    let left = p.x - rect.minX, right = rect.maxX - p.x
                    let down = p.y - rect.minY, up = rect.maxY - p.y
                    let m = min(left, right, down, up)
                    if m == left { p.x = rect.minX - r } else if m == right { p.x = rect.maxX + r }
                    else if m == down { p.y = rect.minY - r } else { p.y = rect.maxY + r }
                } else {
                    let dist = sqrt(dist2)
                    p.x = cx + dx / dist * r
                    p.y = cy + dy / dist * r
                }
            }
        }
        return hit
    }

    // MARK: - Трафик

    private func updateTraffic(dt: TimeInterval) {
        let d = CGFloat(dt)
        let lane = roadWidth / 4
        for car in cars where !car.isPlayer {
            if car.kind == .police {
                drivePolice(car, dt: dt)
                continue
            }
            if car.cruise <= 0 {
                // Припаркованная
                car.knock = CGVector(dx: car.knock.dx * 0.9, dy: car.knock.dy * 0.9)
                car.position = car.position + CGPoint(x: car.knock.dx * d, y: car.knock.dy * d)
                continue
            }
            // Затормозить, если кто-то впереди
            let forward = CGPoint(x: cos(car.heading), y: sin(car.heading))
            var blocked = false
            for other in cars where other !== car {
                let rel = other.position - car.position
                let ahead = rel.x * forward.x + rel.y * forward.y
                let side = abs(rel.x * forward.y - rel.y * forward.x)
                if ahead > 0 && ahead < 70 * s && side < 22 * s { blocked = true; break }
            }
            let rel = lumi.position - car.position
            if rel.x * forward.x + rel.y * forward.y > 0 && rel.length < 70 * s && onFoot { blocked = true }
            car.carSpeed = car.carSpeed.lerp(to: blocked ? 0 : car.cruise, min(1, d * 3))

            let old = car.position
            var p = old + forward * (car.carSpeed * d)
            // Перекрёстки
            for i in 0...blocks {
                let c = roadX(i)
                let crossed: Bool
                switch car.dir {
                case 0: crossed = old.y < c && p.y >= c
                case 2: crossed = old.y > c && p.y <= c
                case 1: crossed = old.x < c && p.x >= c
                default: crossed = old.x > c && p.x <= c
                }
                if crossed && Double.chance(0.45) {
                    let wasVertical = car.dir % 2 == 0
                    let center: CGFloat = wasVertical ? (p.x - (car.dir == 0 ? lane : -lane)) : (p.y + (car.dir == 1 ? lane : -lane))
                    let ix = wasVertical ? center : c
                    let iy = wasVertical ? c : center
                    let options: [Int] = (wasVertical ? [1, 3] : [0, 2]).filter { o in
                        switch o {
                        case 0: return iy < mapSize - roadWidth
                        case 2: return iy > roadWidth
                        case 1: return ix < mapSize - roadWidth
                        default: return ix > roadWidth
                        }
                    }
                    if let nd = options.randomElement() {
                        car.dir = nd
                        switch nd {
                        case 0: p = CGPoint(x: ix + lane, y: iy)
                        case 2: p = CGPoint(x: ix - lane, y: iy)
                        case 1: p = CGPoint(x: ix, y: iy - lane)
                        default: p = CGPoint(x: ix, y: iy + lane)
                        }
                        car.heading = headingFor(nd)
                    }
                    break
                }
            }
            // Разворот у края карты
            let margin = roadWidth / 2
            if p.x < margin || p.x > mapSize - margin || p.y < margin || p.y > mapSize - margin {
                car.dir = (car.dir + 2) % 4
                car.heading = headingFor(car.dir)
                p = old
            }
            if car.spin != 0 {
                car.zRotation += car.spin * d
                car.spin *= 0.92
                if abs(car.spin) < 0.1 { car.spin = 0; car.syncRotation() }
            } else {
                car.syncRotation()
            }
            car.position = p

            // Столкновение с машиной игрока
            if let pc = playerCar, pc.position.distance(to: car.position) < pc.radius + car.radius {
                let push = (car.position - pc.position).normalized
                car.position = pc.position + push * (pc.radius + car.radius + 2)
                if pc.carSpeed > 150 * s {
                    car.spin = CGFloat.rand(-8, 8)
                    wanted += 0.35
                    calmTimer = 0
                    pc.carSpeed *= 0.5
                    Haptics.bump()
                    world.addChild(FX.burst(at: car.position, color: .white, count: 10, power: 0.6))
                    world.addChild(Popups.floating(["БАМ!", "Эй!", "Ой-ой!"].randomElement() ?? "БАМ!", at: car.position,
                                                   color: Palette.peach, size: 16))
                }
            }
        }
        // Поддерживаем трафик
        let civil = cars.filter { $0.kind != .police && $0.cruise > 0 }.count
        if civil < 22 { spawnTrafficCar(anywhere: false) }
    }

    private func drivePolice(_ car: Car, dt: TimeInterval) {
        let d = CGFloat(dt)
        let target = playerCar?.position ?? lumi.position
        let toTarget = target - car.position
        let desired = atan2(toTarget.y, toTarget.x)
        var diff = desired - car.heading
        while diff > .pi { diff -= 2 * .pi }
        while diff < -.pi { diff += 2 * .pi }
        car.heading += diff.clamped(-2.4 * d, 2.4 * d)
        let top: CGFloat = (380 + 40 * min(wanted, 3)) * s
        car.carSpeed = car.carSpeed.lerp(to: wanted > 0.5 ? top : 0, min(1, d * 1.2))
        var p = car.position + CGPoint(x: cos(car.heading), y: sin(car.heading)) * (car.carSpeed * d)
        if resolveObstacles(&p, radius: car.radius) { car.carSpeed *= 0.5 }
        car.position = p
        car.syncRotation()
        if wanted <= 0.5 && car.position.distance(to: target) > size.width {
            car.removeFromParent()
            cars.removeAll { $0 === car }
        }
    }

    private func updatePedestrians(dt: TimeInterval) {
        let d = CGFloat(dt)
        for i in pedestrians.indices {
            var item = pedestrians[i]
            item.timer -= dt
            if item.timer <= 0 {
                let a = CGFloat.rand(0, 2 * .pi)
                item.dir = CGPoint(x: cos(a), y: sin(a))
                item.timer = Double.rand(2, 5)
            }
            var p = item.node.position + item.dir * (40 * s * d)
            if resolveObstacles(&p, radius: 12 * s) { item.dir = item.dir * -1 }
            p.x = p.x.clamped(roadWidth, mapSize - roadWidth)
            p.y = p.y.clamped(roadWidth, mapSize - roadWidth)
            if let car = playerCar, car.carSpeed > 120 * s, car.position.distance(to: p) < car.radius + 16 * s {
                // Прохожий ловко отпрыгивает
                let away = (p - car.position).normalized
                p = p + away * (70 * s)
                item.node.run(.sequence([.scale(to: 1.4, duration: 0.1), .scale(to: 1, duration: 0.1)]))
                world.addChild(Popups.floating(["Эй!", "Осторожно!", "Ай!"].randomElement() ?? "Эй!", at: p, color: .white, size: 14))
                wanted += 0.25
                calmTimer = 0
            }
            item.node.position = p
            item.node.xScale = item.dir.x < 0 ? -abs(item.node.xScale) : abs(item.node.xScale)
            pedestrians[i] = item
        }
    }

    private func updatePickups() {
        let p = playerCar?.position ?? lumi.position
        let r = (playerCar?.radius ?? 16 * s) + 14 * s
        for node in sparks where node.parent != nil && node.position.distance(to: p) < r {
            node.removeFromParent()
            Save.shared.lights += 1
            sessionSparks += 1
        }
        let before = sparks.count
        sparks.removeAll { $0.parent == nil }
        for _ in 0..<(before - sparks.count) { spawnSpark() }

        for item in secretStars where item.node.parent != nil && item.node.position.distance(to: p) < r + 10 * s {
            item.node.removeFromParent()
            var found = foundStars
            found.insert(item.id)
            foundStars = found
            Save.shared.lights += 50
            banner("СЕКРЕТНАЯ ЗВЕЗДА \(found.count)/12", sub: "+50 искр", emoji: "🌟", color: Palette.pink)
            world.addChild(FX.confetti(at: item.node.position, count: 50))
            Haptics.success()
        }
        secretStars.removeAll { $0.node.parent == nil }
    }

    // MARK: - Розыск

    private func updateWanted(dt: TimeInterval) {
        wanted = min(3.5, wanted)
        let level = Int(wanted.rounded(.down))
        wantedLabel.text = level > 0 ? String(repeating: "★", count: level) + String(repeating: "☆", count: 3 - min(level, 3)) : ""
        let police = cars.filter { $0.kind == .police }
        if level > 0 {
            policeSpawnTimer -= dt
            if police.count < level * 2 && policeSpawnTimer <= 0 {
                policeSpawnTimer = 3
                let cop = Car(kind: .police)
                let angle = CGFloat.rand(0, 2 * .pi)
                var spot = (playerCar?.position ?? lumi.position) + CGPoint(x: cos(angle), y: sin(angle)) * (size.width * 0.9)
                resolveObstacles(&spot, radius: cop.radius)
                cop.position = spot
                world.addChild(cop)
                cars.append(cop)
                if police.isEmpty { toast("🚨 Скукополиция Графа выехала на вызов!") }
            }
            // Стряхнуть погоню: подальше от полиции
            let me = playerCar?.position ?? lumi.position
            let near = police.contains { $0.position.distance(to: me) < size.width * 0.7 }
            calmTimer = near ? 0 : calmTimer + dt
            if calmTimer > 7 {
                wanted = max(0, wanted - 1)
                calmTimer = 0
                toast(wanted < 1 ? "😎 Ушёл от погони!" : "Звезда розыска потеряна")
            }
            let catching = police.contains { $0.position.distance(to: me) < (playerCar?.radius ?? 16 * s) + $0.radius + 4 * s }
            bustTimer = catching ? bustTimer + dt : max(0, bustTimer - dt)
            if bustTimer > 1.2 { busted() }
        } else {
            bustTimer = 0
        }
    }

    private func busted() {
        bustTimer = 0
        wanted = 0
        let fine = min(Save.shared.lights, 30)
        Save.shared.lights -= fine
        for cop in cars where cop.kind == .police { cop.removeFromParent() }
        cars.removeAll { $0.kind == .police }
        if let car = playerCar {
            car.isPlayer = false
            car.carSpeed = 0
            car.cruise = 0
            playerCar = nil
            lumi.isHidden = false
            lumi.position = car.position + CGPoint(x: 50 * s, y: 0)
            resolveObstacles(&lumi.position, radius: 14 * s)
        }
        if mission != nil { failMission("Миссия провалена: тебя поймали") }
        banner("ПОЙМАН!", sub: "Скукополиция выписала штраф: −\(fine) ✨", emoji: "🚓", color: Palette.berry)
        Haptics.warning()
    }

    // MARK: - Миссии

    private func updateGivers() {
        guard mission == nil else { return }
        let p = playerCar?.position ?? lumi.position
        for g in givers where g.node.position.distance(to: p) < 50 * s {
            offer(g)
            break
        }
    }

    private var lastOffered: MissionKind?

    private func offer(_ g: MissionGiver) {
        guard lastOffered != g.kind else { return }
        lastOffered = g.kind
        showModal(title: "\(g.emoji) \(g.title)", lines: [g.text], buttons: [
            ("Берусь!", Palette.mint, { [weak self] in self?.startMission(g.kind) }),
            ("Не сейчас", Palette.grey, {})
        ])
        run(.sequence([.wait(forDuration: 4), .run { [weak self] in self?.lastOffered = nil }]))
    }

    private func needsCar(_ kind: MissionKind) -> Bool { kind == .race || kind == .taxi }

    private func startMission(_ kind: MissionKind) {
        if needsCar(kind) && playerCar == nil {
            toast("🚗 Для этой миссии нужна машина — сядь в любую!")
            return
        }
        clearTargets()
        mission = kind
        targetIndex = 0
        missionStage = 0
        let me = playerCar?.position ?? lumi.position
        switch kind {
        case .delivery:
            missionTitle = "📦 Забери посылку"
            let a = farPoint(from: me, min: 500 * s)
            addTarget(at: a, emoji: "📦")
            missionTimer = 40
            missionReward = 80
        case .race:
            missionTitle = "🏁 Гонка: флажки"
            var last = me
            for _ in 0..<6 {
                let p = farPoint(from: last, min: 350 * s, max: 900 * s)
                addTarget(at: p, emoji: "🏁")
                last = p
            }
            missionTimer = 75
            missionReward = 150
            showOnlyCurrentTarget()
        case .taxi:
            missionTitle = "🚕 Забери пассажира"
            addTarget(at: farPoint(from: me, min: 400 * s), emoji: ["🧑", "👵", "🧑‍🎤", "👨"].randomElement() ?? "🧑")
            missionTimer = 45
            missionReward = 100
        case .hunt:
            missionTitle = "😴 Разгони Зевунов"
            let center = farPoint(from: me, min: 300 * s, max: 800 * s)
            for _ in 0..<8 {
                var p = center + CGPoint(x: CGFloat.rand(-300, 300) * s, y: CGFloat.rand(-300, 300) * s)
                resolveObstacles(&p, radius: 20 * s)
                addTarget(at: p, emoji: "😴")
            }
            missionTimer = 90
            missionReward = 120
        case .gifts:
            missionTitle = "🎁 Собери подарки"
            for _ in 0..<8 { addTarget(at: randomRoadPoint().0, emoji: "🎁") }
            missionTimer = 120
            missionReward = 130
        }
        banner(missionTitle, sub: "Следуй за стрелкой и меткой на карте", emoji: nil, color: Palette.mint)
    }

    private func farPoint(from p: CGPoint, min minD: CGFloat, max maxD: CGFloat = .greatestFiniteMagnitude) -> CGPoint {
        var best = randomRoadPoint().0
        for _ in 0..<30 {
            let c = randomRoadPoint().0
            let d = c.distance(to: p)
            if d >= minD && d <= maxD { return c }
            best = c
        }
        return best
    }

    private func addTarget(at p: CGPoint, emoji: String) {
        let node = SKNode()
        node.position = p
        node.zPosition = 28
        let ring = SKShapeNode(circleOfRadius: 40 * s)
        ring.fillColor = Palette.berry.withAlpha(0.2)
        ring.strokeColor = Palette.berry
        ring.lineWidth = 4
        node.addChild(ring)
        ring.run(.repeatForever(.sequence([.scale(to: 1.2, duration: 0.4), .scale(to: 1, duration: 0.4)])))
        node.addChild(SKLabelNode.emoji(emoji, size: 34 * s))
        world.addChild(node)
        targets.append(node)
    }

    private func showOnlyCurrentTarget() {
        for (i, t) in targets.enumerated() { t.isHidden = i != targetIndex }
    }

    private func clearTargets() {
        targets.forEach { $0.removeFromParent() }
        targets.removeAll()
    }

    private var currentTarget: SKNode? {
        guard mission != nil else { return nil }
        switch mission {
        case .some(.hunt), .some(.gifts):
            let me = playerCar?.position ?? lumi.position
            return targets.filter { $0.parent != nil }.min { $0.position.distance(to: me) < $1.position.distance(to: me) }
        default:
            return targetIndex < targets.count ? targets[targetIndex] : nil
        }
    }

    private func updateMission(dt: TimeInterval) {
        guard let kind = mission else {
            missionLabel.text = ""
            arrow.isHidden = true
            return
        }
        missionTimer -= dt
        let me = playerCar?.position ?? lumi.position
        let reach = (playerCar?.radius ?? 16 * s) + 34 * s
        missionLabel.text = "\(missionTitle)  ⏱ \(Int(max(0, missionTimer)))"

        if missionTimer <= 0 {
            failMission("Время вышло!")
            return
        }

        switch kind {
        case .delivery, .taxi:
            if let t = currentTarget, t.position.distance(to: me) < reach {
                if missionStage == 0 {
                    if kind == .taxi && playerCar == nil {
                        missionLabel.text = "Нужна машина!"
                        break
                    }
                    t.removeFromParent()
                    missionStage = 1
                    targetIndex = targets.count
                    let dest = farPoint(from: me, min: 700 * s)
                    addTarget(at: dest, emoji: "🏁")
                    missionTimer = Double(dest.distance(to: me) / (230 * s)) + 15
                    missionTitle = kind == .taxi ? "🚕 Вези пассажира" : "📦 Доставь посылку"
                    if kind == .taxi {
                        let chat = [
                            "Пассажир: «Быстрее! Я опаздываю на скучное совещание у Графа!»",
                            "Пассажир: «Это правда, что Люми — светлячок? Круто!»",
                            "Пассажир: «Только не через Конфетный квартал, там пончики кусаются»"
                        ]
                        toast(chat.randomElement() ?? "")
                    }
                    Haptics.success()
                } else {
                    completeMission(bonus: Int(missionTimer) * 2)
                }
            }
        case .race:
            if let t = currentTarget, t.position.distance(to: me) < reach {
                t.removeFromParent()
                targetIndex += 1
                Haptics.light()
                if targetIndex >= targets.count {
                    completeMission(bonus: Int(missionTimer) * 3)
                } else {
                    showOnlyCurrentTarget()
                    world.addChild(Popups.floating("Флажок \(targetIndex)/\(targets.count)", at: me, color: Palette.sun, size: 18))
                }
            }
        case .hunt, .gifts:
            for t in targets where t.parent != nil {
                if kind == .hunt {
                    t.position = t.position + CGPoint(x: CGFloat.rand(-1, 1) * 2 * s, y: CGFloat.rand(-1, 1) * 2 * s)
                }
                if t.position.distance(to: me) < reach {
                    t.removeFromParent()
                    world.addChild(FX.burst(at: t.position, color: kind == .hunt ? Palette.lavender : Palette.pink, count: 20))
                    Haptics.light()
                }
            }
            let left = targets.filter { $0.parent != nil }.count
            missionLabel.text = "\(missionTitle): осталось \(left)  ⏱ \(Int(max(0, missionTimer)))"
            if left == 0 { completeMission(bonus: Int(missionTimer)) }
        }

        // Стрелка-навигатор
        if let t = currentTarget {
            let v = t.position - me
            let a = atan2(v.y, v.x)
            arrow.isHidden = v.length < 120 * s
            arrow.position = me + CGPoint(x: cos(a), y: sin(a)) * (60 * s)
            arrow.zRotation = a - .pi / 2
        } else {
            arrow.isHidden = true
        }
    }

    private func completeMission(bonus: Int) {
        let total = missionReward + max(0, bonus)
        Save.shared.lights += total
        sessionSparks += total
        clearTargets()
        mission = nil
        arrow.isHidden = true
        missionLabel.text = ""
        banner("МИССИЯ ВЫПОЛНЕНА!", sub: "+\(total) ✨", emoji: "🏆", color: Palette.sun)
        world.addChild(FX.confetti(at: playerCar?.position ?? lumi.position, count: 80))
        Haptics.success()
        _ = Badges.check()
    }

    private func failMission(_ reason: String) {
        clearTargets()
        mission = nil
        arrow.isHidden = true
        missionLabel.text = ""
        banner(reason, sub: "Можно взять миссию снова у жителя с «!»", emoji: "⌛️", color: Palette.grey)
        Haptics.warning()
    }

    // MARK: - HUD

    private func refreshActionButton() {
        if playerCar != nil {
            actionButton.isHidden = false
            actionButton.setIcon("🚶")
            actionButton.setCaption("Выйти")
            nitroButton.isHidden = false
            nitroButton.alpha = nitroCooldown > 0 ? 0.4 : 1
        } else {
            let near = nearestCar(maxDistance: 80 * s) != nil
            actionButton.isHidden = !near
            actionButton.setIcon("🚗")
            actionButton.setCaption("Сесть")
            nitroButton.isHidden = true
        }
    }

    private func updateMinimap() {
        let side = 120 * s
        let k = side / mapSize
        let me = playerCar?.position ?? lumi.position
        minimapDots["player"]?.position = CGPoint(x: me.x * k - side / 2, y: me.y * k - side / 2)
        if let t = currentTarget {
            minimapDots["target"]?.isHidden = false
            minimapDots["target"]?.position = CGPoint(x: t.position.x * k - side / 2, y: t.position.y * k - side / 2)
        } else {
            minimapDots["target"]?.isHidden = true
        }
        let police = cars.filter { $0.kind == .police }
        while policeDots.count < police.count {
            let dot = SKShapeNode(circleOfRadius: 3 * s)
            dot.fillColor = SKColor(hex: 0x2E6BFF)
            dot.lineWidth = 0
            dot.zPosition = 3
            minimap.addChild(dot)
            policeDots.append(dot)
        }
        for (i, dot) in policeDots.enumerated() {
            if i < police.count {
                dot.isHidden = false
                dot.position = CGPoint(x: police[i].position.x * k - side / 2, y: police[i].position.y * k - side / 2)
            } else {
                dot.isHidden = true
            }
        }
    }

    override func worldTap(at worldPoint: CGPoint) {
        // В городе управление — джойстиком и кнопками
    }
}
