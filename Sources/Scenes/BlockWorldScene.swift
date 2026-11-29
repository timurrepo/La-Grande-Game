//
//  BlockWorldScene.swift
//  КУБОГРАД — песочница в духе Minecraft (вид сбоку).
//  Генерация гор, пещер, деревьев, озёр и руды; копай и строй 16 видами блоков;
//  динамит с цепной реакцией; день и ночь; «Творчество» и «Выживание»; мир сохраняется.
//

import SpriteKit
import UIKit

// MARK: - Блоки

enum Block: UInt8, CaseIterable {
    case air = 0, grass, dirt, stone, log, leaves, sand, water, planks, brick, glass, gold, diamond, neon, snow, tnt, bedrock

    var name: String {
        switch self {
        case .air: return "Воздух"
        case .grass: return "Трава"
        case .dirt: return "Земля"
        case .stone: return "Камень"
        case .log: return "Бревно"
        case .leaves: return "Листва"
        case .sand: return "Песок"
        case .water: return "Вода"
        case .planks: return "Доски"
        case .brick: return "Кирпич"
        case .glass: return "Стекло"
        case .gold: return "Золотая руда"
        case .diamond: return "Алмазная руда"
        case .neon: return "Неон"
        case .snow: return "Снег"
        case .tnt: return "Динамит"
        case .bedrock: return "Коренная порода"
        }
    }

    var isSolid: Bool {
        switch self {
        case .air, .water: return false
        default: return true
        }
    }

    /// Можно ли ставить блок руками (и показывать в панели).
    static let placeable: [Block] = [.grass, .dirt, .stone, .planks, .log, .brick, .glass, .neon, .sand, .leaves, .snow, .water, .tnt, .gold, .diamond]

    /// Искры за добычу в «Выживании».
    var sparkReward: Int {
        switch self {
        case .gold: return 5
        case .diamond: return 15
        default: return 0
        }
    }

    var base: (UInt32, UInt32) {
        switch self {
        case .air: return (0, 0)
        case .grass: return (0x6B4A2B, 0x5BD06A)
        case .dirt: return (0x7A5532, 0x5E3F22)
        case .stone: return (0x8A8A96, 0x6E6E7A)
        case .log: return (0x8B5A2B, 0x6A4220)
        case .leaves: return (0x3FAF4F, 0x2E8A3C)
        case .sand: return (0xE8D58A, 0xD4BE6E)
        case .water: return (0x3A8CFF, 0x2A6FDB)
        case .planks: return (0xC89A5A, 0xA87A40)
        case .brick: return (0xB5523B, 0x8E3B2A)
        case .glass: return (0xCFF4FF, 0x9FE0F5)
        case .gold: return (0x8A8A96, 0xFFD23C)
        case .diamond: return (0x8A8A96, 0x4FF0FF)
        case .neon: return (0xFF4FD8, 0x8A5CFF)
        case .snow: return (0xF4FAFF, 0xD6E8F5)
        case .tnt: return (0xE0352B, 0xF4F4F4)
        case .bedrock: return (0x3A3A44, 0x22222A)
        }
    }
}

// MARK: - Пиксельные текстуры блоков

enum BlockTextures {
    private static var cache: [Block: SKTexture] = [:]

    static func texture(_ b: Block) -> SKTexture {
        if let t = cache[b] { return t }
        let px = 16
        let size = CGSize(width: px, height: px)
        var rng = SeededRandom(seed: UInt64(b.rawValue) &* 977)
        let (a, c) = b.base
        let colorA = SKColor(hex: a)
        let colorB = SKColor(hex: c)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let g = ctx.cgContext
            for y in 0..<px {
                for x in 0..<px {
                    let r = Double(rng.next() % 1000) / 1000
                    var col = colorA
                    switch b {
                    case .grass:
                        col = y < 4 + Int(r * 2) ? colorB : colorA
                    case .gold, .diamond:
                        let ore = (x % 5 == 1 || x % 5 == 2) && (y % 6 == 2 || y % 6 == 3) && r > 0.25
                        col = ore ? colorB : (r > 0.5 ? colorA : SKColor(hex: 0x7A7A86))
                    case .log:
                        col = (x % 5 == 0) ? colorB : colorA
                    case .planks:
                        col = (y % 4 == 0) ? colorB : colorA
                    case .brick:
                        let row = y / 4
                        let edgeX = (x + (row % 2) * 4) % 8 == 0
                        col = (y % 4 == 0 || edgeX) ? SKColor(hex: 0xD8C8B8) : (r > 0.5 ? colorA : colorB)
                    case .glass:
                        let frame = x == 0 || y == 0 || x == px - 1 || y == px - 1
                        let shine = x == y && x > 3 && x < 8
                        col = frame ? colorB : (shine ? .white : colorA.withAlphaComponent(0.35))
                    case .tnt:
                        col = (y > 5 && y < 10) ? colorB : colorA
                        if y > 5 && y < 10 && x > 4 && x < 11 && r > 0.4 { col = .black }
                    case .neon:
                        col = r > 0.5 ? colorA : colorB
                        if x == 0 || y == 0 || x == px - 1 || y == px - 1 { col = .white }
                    case .water:
                        col = (y + x / 3) % 5 == 0 ? colorB : colorA.withAlphaComponent(0.85)
                    default:
                        col = r > 0.5 ? colorA : colorB
                    }
                    g.setFillColor(col.cgColor)
                    g.fill(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
        }
        let t = SKTexture(image: image)
        t.filteringMode = .nearest
        cache[b] = t
        return t
    }
}

// MARK: - Хранилище мира

struct BlockWorldData {
    static let width = 160
    static let height = 64
    var blocks: [UInt8]
    var seed: UInt64

    subscript(x: Int, y: Int) -> Block {
        get {
            guard x >= 0, y >= 0, x < BlockWorldData.width, y < BlockWorldData.height else { return x < 0 || x >= BlockWorldData.width ? .bedrock : .air }
            return Block(rawValue: blocks[y * BlockWorldData.width + x]) ?? .air
        }
        set {
            guard x >= 0, y >= 0, x < BlockWorldData.width, y < BlockWorldData.height else { return }
            blocks[y * BlockWorldData.width + x] = newValue.rawValue
        }
    }

    static func generate(seed: UInt64) -> BlockWorldData {
        var w = BlockWorldData(blocks: Array(repeating: 0, count: width * height), seed: seed)
        var rng = SeededRandom(seed: seed)
        let p1 = Double(rng.next() % 1000) / 100
        let p2 = Double(rng.next() % 1000) / 100
        let sea = 30
        var heights: [Int] = []
        for x in 0..<width {
            let fx = Double(x)
            let h = 34 + 6 * sin(fx * 0.07 + p1) + 4 * sin(fx * 0.17 + p2) + 2 * sin(fx * 0.41)
            heights.append(Int(h))
        }
        for x in 0..<width {
            let h = heights[x]
            for y in 0..<height {
                var b: Block = .air
                if y == 0 {
                    b = .bedrock
                } else if y < h - 4 {
                    b = .stone
                    let r = rng.next() % 1000
                    if y < 14 && r < 8 { b = .diamond } else if y < 26 && r < 22 { b = .gold }
                } else if y < h {
                    b = .dirt
                } else if y == h {
                    if h <= sea + 1 { b = .sand } else if h >= 42 { b = .snow } else { b = .grass }
                } else if y <= sea {
                    b = .water
                }
                w[x, y] = b
            }
        }
        // Пещеры-«червяки»
        for _ in 0..<10 {
            var cx = Double(rng.next() % UInt64(width))
            var cy = Double(5 + rng.next() % 22)
            var angle = Double(rng.next() % 628) / 100
            for _ in 0..<60 {
                let r = 1 + Int(rng.next() % 2)
                for dx in -r...r {
                    for dy in -r...r where dx * dx + dy * dy <= r * r + 1 {
                        let x = Int(cx) + dx
                        let y = Int(cy) + dy
                        if y > 0 && w[x, y] != .water { w[x, y] = .air }
                    }
                }
                angle += Double(Int(rng.next() % 100) - 50) / 120
                cx += cos(angle) * 1.4
                cy += sin(angle) * 0.8
                cy = min(max(cy, 3), 30)
            }
        }
        // Деревья
        var x = 4
        while x < width - 4 {
            let h = heights[x]
            if w[x, h] == .grass && rng.next() % 100 < 30 {
                let trunk = 4 + Int(rng.next() % 3)
                for i in 1...trunk { w[x, h + i] = .log }
                let top = h + trunk
                for dx in -2...2 {
                    for dy in -1...2 where abs(dx) + max(0, dy) < 4 {
                        if w[x + dx, top + dy] == .air { w[x + dx, top + dy] = .leaves }
                    }
                }
                x += 5
            } else {
                x += 1
            }
        }
        return w
    }

    // MARK: Сохранение

    private static let key = "lumi2.blockworld"
    private static let seedKey = "lumi2.blockworld.seed"

    static func load() -> BlockWorldData? {
        guard let data = UserDefaults.standard.data(forKey: key), data.count == width * height else { return nil }
        let seed = UInt64(UserDefaults.standard.integer(forKey: seedKey))
        return BlockWorldData(blocks: [UInt8](data), seed: seed)
    }

    func save() {
        UserDefaults.standard.set(Data(blocks), forKey: BlockWorldData.key)
        UserDefaults.standard.set(Int(seed % UInt64(Int.max)), forKey: BlockWorldData.seedKey)
    }

    static func erase() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

// MARK: - Сцена

final class BlockWorldScene: ModeScene {
    private enum Tool { case mine, build }

    private var world = BlockWorldData.generate(seed: 1)
    private var tileMap: SKTileMapNode!
    private var groups: [Block: SKTileGroup] = [:]
    private var tile: CGFloat { 30 * Layout.scale }

    private let hero = Lumi()
    private var velocity = CGVector.zero
    private var onGround = false
    private var hoverEnergy: CGFloat = 1
    private var jumpHeld = false
    private var tool: Tool = .build
    private var selected: Block = .planks
    private var creative = true
    private var inventory: [Block: Int] = [:]
    private var dayTime: CGFloat = 0.3
    private let nightOverlay = SKSpriteNode(color: SKColor(hex: 0x0A0830), size: .zero)
    private let cursor = SKShapeNode()
    private var hotbar: [(Block, SKNode)] = []
    private var hotbarNode = SKNode()
    private var countLabels: [Block: SKLabelNode] = [:]
    private var toolButton: ActionButton!
    private var modeButton: ActionButton!
    private var jumpButton: ActionButton!
    private var menuButton: ActionButton!
    private var sparksEarned = 0
    private var hotbarPage = 0
    private var stars: [SKSpriteNode] = []
    private var autosave: TimeInterval = 0

    private static let creativeKey = "lumi2.blockworld.creative"
    private static let inventoryKey = "lumi2.blockworld.inventory"

    // MARK: Подготовка

    override func setup() {
        backgroundColor = SKColor(hex: 0x8ED8FF)
        if let saved = BlockWorldData.load() {
            world = saved
        } else {
            world = BlockWorldData.generate(seed: UInt64(Date().timeIntervalSince1970))
        }
        creative = UserDefaults.standard.object(forKey: BlockWorldScene.creativeKey) as? Bool ?? true
        loadInventory()
        buildTileMap()

        hero.applyCurrentLook(trailTarget: self)
        hero.zPosition = 10
        addChild(hero)
        spawnHero()

        cursor.path = CGPath(rect: CGRect(x: 0, y: 0, width: tile, height: tile), transform: nil)
        cursor.strokeColor = .white
        cursor.lineWidth = 3
        cursor.zPosition = 9
        cursor.isHidden = true
        addChild(cursor)

        nightOverlay.zPosition = -1
        nightOverlay.alpha = 0
        cam.addChild(nightOverlay)
        for _ in 0..<40 {
            let star = SKSpriteNode(texture: TextureFactory.glow, size: CGSize(width: 8 * s, height: 8 * s))
            star.blendMode = .add
            star.zPosition = -2
            star.alpha = 0
            cam.addChild(star)
            stars.append(star)
        }

        jumpButton = ActionButton(icon: "⬆️", caption: "Прыжок", diameter: 84, color: Palette.sky)
        jumpButton.onPress = { [weak self] in self?.jumpPressed() }
        jumpButton.onRelease = { [weak self] in self?.jumpHeld = false }
        addAction(jumpButton)

        toolButton = ActionButton(icon: "🧱", caption: "Строю", diameter: 62, color: Palette.peach)
        toolButton.onPress = { [weak self] in self?.toggleTool() }
        addAction(toolButton)

        modeButton = ActionButton(icon: creative ? "🎨" : "⛏", caption: creative ? "Творчество" : "Выживание", diameter: 50, color: Palette.mint)
        modeButton.onPress = { [weak self] in self?.toggleMode() }
        addAction(modeButton)

        menuButton = ActionButton(icon: "🌍", caption: "Мир", diameter: 50, color: Palette.lavender)
        menuButton.onPress = { [weak self] in self?.worldMenu() }
        addAction(menuButton)

        cam.addChild(hotbarNode)
        layoutHUD()
        buildHotbar()
        updateTool()

        let title = SKLabelNode.make("⛏ КУБОГРАД", size: 18 * s, color: .white, font: Fonts.main)
        title.name = "title"
        hud.addChild(title)
        layoutHUD()
        banner("КУБОГРАД", sub: "Копай, строй, взрывай! Нажимай на блоки рядом с Люми.", emoji: "⛏", color: Palette.mint)
    }

    override func layoutHUD() {
        let w = size.width / 2
        let h = size.height / 2
        let bottom = -h + max(insets.bottom, 10)
        jumpButton?.position = CGPoint(x: w - insets.right - 70 * s, y: bottom + 90 * s)
        toolButton?.position = CGPoint(x: w - insets.right - 160 * s, y: bottom + 70 * s)
        modeButton?.position = CGPoint(x: w - insets.right - 40 * s, y: h - max(insets.top, 16) - 34 * s)
        menuButton?.position = CGPoint(x: w - insets.right - 100 * s, y: h - max(insets.top, 16) - 34 * s)
        hud.childNode(withName: "title")?.position = CGPoint(x: 0, y: h - max(insets.top, 16) - 34 * s)
        hotbarNode.position = CGPoint(x: 0, y: bottom + 200 * s)
        hotbarNode.zPosition = Z.hud
        nightOverlay.size = CGSize(width: size.width * 1.2, height: size.height * 1.2)
        for star in stars {
            star.position = CGPoint(x: CGFloat.rand(-w, w), y: CGFloat.rand(0, h))
        }
    }

    private func buildTileMap() {
        var list: [SKTileGroup] = []
        for b in Block.allCases where b != .air {
            let def = SKTileDefinition(texture: BlockTextures.texture(b), size: CGSize(width: tile, height: tile))
            let group = SKTileGroup(tileDefinition: def)
            group.name = b.name
            groups[b] = group
            list.append(group)
        }
        let set = SKTileSet(tileGroups: list)
        let map = SKTileMapNode(tileSet: set, columns: BlockWorldData.width, rows: BlockWorldData.height,
                                tileSize: CGSize(width: tile, height: tile))
        map.anchorPoint = .zero
        map.position = .zero
        for y in 0..<BlockWorldData.height {
            for x in 0..<BlockWorldData.width {
                let b = world[x, y]
                if b != .air { map.setTileGroup(groups[b], forColumn: x, row: y) }
            }
        }
        addChild(map)
        tileMap = map
    }

    private func spawnHero() {
        let x = BlockWorldData.width / 2
        var y = BlockWorldData.height - 2
        while y > 1 && !world[x, y - 1].isSolid { y -= 1 }
        hero.position = CGPoint(x: (CGFloat(x) + 0.5) * tile, y: CGFloat(y) * tile + heroHalf.height + 2)
        velocity = .zero
    }

    private var heroHalf: CGSize { CGSize(width: tile * 0.35, height: tile * 0.45) }

    // MARK: Панель блоков

    private func buildHotbar() {
        hotbarNode.removeAllChildren()
        hotbar.removeAll()
        countLabels.removeAll()
        let perPage = Layout.isPad ? 10 : 7
        let list = Block.placeable
        let pages = Int(ceil(Double(list.count) / Double(perPage)))
        hotbarPage = hotbarPage % max(1, pages)
        let pageItems = Array(list.dropFirst(hotbarPage * perPage).prefix(perPage))
        let slot = 46 * s
        let total = CGFloat(pageItems.count + 1) * slot
        for (i, b) in pageItems.enumerated() {
            let node = SKNode()
            node.position = CGPoint(x: -total / 2 + slot * (CGFloat(i) + 0.5), y: 0)
            let bg = SKShapeNode(rectOf: CGSize(width: slot - 4 * s, height: slot - 4 * s), cornerRadius: 8 * s)
            bg.fillColor = SKColor(white: 0, alpha: 0.35)
            bg.strokeColor = b == selected ? Palette.sun : SKColor(white: 1, alpha: 0.3)
            bg.lineWidth = b == selected ? 4 : 2
            node.addChild(bg)
            let icon = SKSpriteNode(texture: BlockTextures.texture(b), size: CGSize(width: slot * 0.6, height: slot * 0.6))
            node.addChild(icon)
            if !creative {
                let count = SKLabelNode.make("\(inventory[b] ?? 0)", size: 11 * s, color: .white, font: Fonts.main)
                count.position = CGPoint(x: slot * 0.25, y: -slot * 0.3)
                node.addChild(count)
                countLabels[b] = count
            }
            hotbarNode.addChild(node)
            hotbar.append((b, node))
        }
        let more = SKLabelNode.make("▶", size: 22 * s, color: .white, font: Fonts.main)
        more.position = CGPoint(x: total / 2 - slot / 2, y: 0)
        more.name = "more"
        hotbarNode.addChild(more)
    }

    private func hotbarHit(_ hudPoint: CGPoint) -> Bool {
        let local = CGPoint(x: hudPoint.x - hotbarNode.position.x, y: hudPoint.y - hotbarNode.position.y)
        let slot = 46 * s
        guard abs(local.y) < slot / 2 else { return false }
        if let more = hotbarNode.childNode(withName: "more"), abs(local.x - more.position.x) < slot / 2 {
            hotbarPage += 1
            buildHotbar()
            Haptics.tap()
            return true
        }
        for (b, node) in hotbar where abs(local.x - node.position.x) < slot / 2 {
            selected = b
            tool = .build
            updateTool()
            buildHotbar()
            Haptics.tap()
            return true
        }
        return false
    }

    // MARK: Кнопки

    private func jumpPressed() {
        jumpHeld = true
        if onGround {
            velocity.dy = 11.5 * tile
            onGround = false
        } else if isInWater {
            velocity.dy = 6 * tile
        }
    }

    private func toggleTool() {
        tool = tool == .mine ? .build : .mine
        updateTool()
    }

    private func updateTool() {
        toolButton.setIcon(tool == .mine ? "⛏" : "🧱")
        toolButton.setCaption(tool == .mine ? "Копаю" : "Строю: \(selected.name)")
    }

    private func toggleMode() {
        creative.toggle()
        UserDefaults.standard.set(creative, forKey: BlockWorldScene.creativeKey)
        modeButton.setIcon(creative ? "🎨" : "⛏")
        modeButton.setCaption(creative ? "Творчество" : "Выживание")
        buildHotbar()
        toast(creative ? "🎨 Творчество: бесконечные блоки" : "⛏ Выживание: добывай блоки, руда даёт искры")
    }

    private func worldMenu() {
        showModal(title: "🌍 Мир", lines: [
            "Размер: \(BlockWorldData.width)×\(BlockWorldData.height) блоков",
            "Искр за сессию: \(sparksEarned) ✨",
            "Мир сохраняется автоматически"
        ], buttons: [
            ("Вернуться к спавну", Palette.sky, { [weak self] in self?.spawnHero() }),
            ("Новый мир", Palette.berry, { [weak self] in self?.confirmNewWorld() }),
            ("Закрыть", Palette.grey, {})
        ])
    }

    private func confirmNewWorld() {
        showModal(title: "Точно новый мир?", lines: ["Текущий мир исчезнет навсегда."], buttons: [
            ("Да, создать!", Palette.berry, { [weak self] in self?.regenerate() }),
            ("Отмена", Palette.grey, {})
        ])
    }

    private func regenerate() {
        BlockWorldData.erase()
        world = BlockWorldData.generate(seed: UInt64(Date().timeIntervalSince1970))
        tileMap.removeFromParent()
        buildTileMap()
        spawnHero()
        world.save()
        banner("Новый мир создан!", emoji: "🌍", color: Palette.mint)
    }

    // MARK: Мир: копать и строить

    override func worldTap(at p: CGPoint) {
        if hotbarHit(p - cam.position) { return }
        let cx = Int(floor(p.x / tile))
        let cy = Int(floor(p.y / tile))
        let heroTile = CGPoint(x: hero.position.x / tile, y: hero.position.y / tile)
        let dist = CGPoint(x: CGFloat(cx) + 0.5, y: CGFloat(cy) + 0.5).distance(to: heroTile)
        guard dist <= 5.5 else {
            toast("Слишком далеко — подойди ближе")
            return
        }
        cursor.position = CGPoint(x: CGFloat(cx) * tile, y: CGFloat(cy) * tile)
        cursor.isHidden = false
        cursor.removeAllActions()
        cursor.run(.sequence([.wait(forDuration: 0.6), .hide()]))

        let current = world[cx, cy]
        switch tool {
        case .mine:
            guard current != .air, current != .bedrock, current != .water else { return }
            if current == .tnt {
                ignite(cx, cy)
                return
            }
            setBlock(.air, cx, cy)
            breakFX(current, cx, cy)
            if !creative {
                inventory[current, default: 0] += 1
                if current.sparkReward > 0 {
                    sparksEarned += current.sparkReward
                    Save.shared.lights += current.sparkReward
                    popup("+\(current.sparkReward) ✨", at: center(cx, cy), color: Palette.sun)
                }
                refreshCounts()
            }
            Haptics.light()
        case .build:
            guard current == .air || current == .water else { return }
            if overlapsHero(cx, cy) { return }
            if !creative {
                guard (inventory[selected] ?? 0) > 0 else {
                    toast("Нет блока «\(selected.name)» — добудь его!")
                    return
                }
                inventory[selected, default: 0] -= 1
                refreshCounts()
            }
            setBlock(selected, cx, cy)
            let node = SKSpriteNode(texture: BlockTextures.texture(selected), size: CGSize(width: tile, height: tile))
            node.position = center(cx, cy)
            node.zPosition = 8
            node.setScale(0.4)
            addChild(node)
            node.run(.sequence([.scale(to: 1, duration: 0.08), .removeFromParent()]))
            Haptics.tap()
        }
    }

    private func center(_ x: Int, _ y: Int) -> CGPoint {
        CGPoint(x: (CGFloat(x) + 0.5) * tile, y: (CGFloat(y) + 0.5) * tile)
    }

    private func setBlock(_ b: Block, _ x: Int, _ y: Int) {
        world[x, y] = b
        tileMap.setTileGroup(b == .air ? nil : groups[b], forColumn: x, row: y)
    }

    private func overlapsHero(_ x: Int, _ y: Int) -> Bool {
        let rect = CGRect(x: CGFloat(x) * tile, y: CGFloat(y) * tile, width: tile, height: tile)
        let h = heroHalf
        let heroRect = CGRect(x: hero.position.x - h.width, y: hero.position.y - h.height, width: h.width * 2, height: h.height * 2)
        return rect.intersects(heroRect)
    }

    private func breakFX(_ b: Block, _ x: Int, _ y: Int) {
        let e = SKEmitterNode()
        e.particleTexture = BlockTextures.texture(b)
        e.particleBirthRate = 2000
        e.numParticlesToEmit = 10
        e.particleLifetime = 0.6
        e.emissionAngleRange = .pi * 2
        e.particleSpeed = 120 * s
        e.particleSpeedRange = 60 * s
        e.yAcceleration = -500 * s
        e.particleScale = 0.25 * s
        e.particleAlphaSpeed = -1.4
        e.position = center(x, y)
        e.zPosition = 9
        e.run(.sequence([.wait(forDuration: 0.8), .removeFromParent()]))
        addChild(e)
    }

    private func popup(_ text: String, at p: CGPoint, color: SKColor) {
        addChild(Popups.floating(text, at: p, color: color, size: 16))
    }

    private func refreshCounts() {
        for (b, label) in countLabels { label.text = "\(inventory[b] ?? 0)" }
    }

    // MARK: Динамит

    private func ignite(_ x: Int, _ y: Int) {
        guard world[x, y] == .tnt else { return }
        let flash = SKSpriteNode(color: .white, size: CGSize(width: tile, height: tile))
        flash.position = center(x, y)
        flash.zPosition = 9
        addChild(flash)
        flash.run(.sequence([
            .repeat(.sequence([.fadeAlpha(to: 0.9, duration: 0.15), .fadeAlpha(to: 0, duration: 0.15)]), count: 4),
            .removeFromParent(),
            .run { [weak self] in self?.explode(x, y) }
        ]))
        Haptics.warning()
    }

    private func explode(_ x: Int, _ y: Int) {
        guard world[x, y] == .tnt else { return }
        setBlock(.air, x, y)
        let r = 3
        var chain: [(Int, Int)] = []
        for dx in -r...r {
            for dy in -r...r where dx * dx + dy * dy <= r * r {
                let b = world[x + dx, y + dy]
                if b == .tnt { chain.append((x + dx, y + dy)); continue }
                if b != .air && b != .bedrock {
                    setBlock(.air, x + dx, y + dy)
                    if !creative && Double.chance(0.3) { inventory[b, default: 0] += 1 }
                }
            }
        }
        refreshCounts()
        addChild(FX.burst(at: center(x, y), color: SKColor(hex: 0xFF7A2E), count: 60, power: 2))
        addChild(FX.ring(at: center(x, y), color: .white, radius: tile * 4))
        let d = hero.position.distance(to: center(x, y))
        if d < tile * 5 {
            let dir = (hero.position - center(x, y)).normalized
            velocity = CGVector(dx: dir.x * 14 * tile, dy: max(dir.y, 0.5) * 14 * tile)
        }
        cam.run(.sequence([.moveBy(x: 10, y: 0, duration: 0.04), .moveBy(x: -20, y: 0, duration: 0.06), .moveBy(x: 10, y: 0, duration: 0.04)]))
        Haptics.bump()
        for (cx, cy) in chain {
            run(.sequence([.wait(forDuration: 0.15), .run { [weak self] in self?.explode(cx, cy) }]))
        }
    }

    // MARK: Физика

    private var isInWater: Bool {
        world[Int(floor(hero.position.x / tile)), Int(floor(hero.position.y / tile))] == .water
    }

    private func solidAt(_ x: CGFloat, _ y: CGFloat) -> Bool {
        world[Int(floor(x / tile)), Int(floor(y / tile))].isSolid
    }

    private func collides(at p: CGPoint) -> Bool {
        let h = heroHalf
        let pts = [
            CGPoint(x: p.x - h.width, y: p.y - h.height), CGPoint(x: p.x + h.width, y: p.y - h.height),
            CGPoint(x: p.x - h.width, y: p.y + h.height), CGPoint(x: p.x + h.width, y: p.y + h.height),
            CGPoint(x: p.x - h.width, y: p.y), CGPoint(x: p.x + h.width, y: p.y)
        ]
        return pts.contains { solidAt($0.x, $0.y) }
    }

    override func tick(dt: TimeInterval) {
        let d = CGFloat(dt)
        let water = isInWater
        let speed = (water ? 3.2 : 5.5) * tile
        velocity.dx = velocity.dx.lerp(to: joystick.vector.dx * speed, min(1, d * 12))
        let gravity = (water ? 8 : 30) * tile
        velocity.dy -= gravity * d
        if water { velocity.dy = max(velocity.dy, -3 * tile) }

        // Светлячок умеет немного парить
        if jumpHeld && !onGround && !water && hoverEnergy > 0 && velocity.dy < 2 * tile {
            velocity.dy = max(velocity.dy, 2.5 * tile)
            hoverEnergy -= d * 0.7
        }
        if onGround { hoverEnergy = min(1, hoverEnergy + d * 1.5) }
        velocity.dy = max(velocity.dy, -20 * tile)

        var p = hero.position
        let nx = CGPoint(x: p.x + velocity.dx * d, y: p.y)
        if !collides(at: nx) { p = nx } else {
            // Автоподъём на ступеньку в 1 блок
            let step = CGPoint(x: nx.x, y: nx.y + tile * 1.02)
            if onGround && !collides(at: step) { p = step } else { velocity.dx = 0 }
        }
        let ny = CGPoint(x: p.x, y: p.y + velocity.dy * d)
        onGround = false
        if !collides(at: ny) {
            p = ny
        } else {
            if velocity.dy < 0 { onGround = true }
            velocity.dy = 0
        }
        p.x = p.x.clamped(heroHalf.width, CGFloat(BlockWorldData.width) * tile - heroHalf.width)
        if p.y < 0 { spawnHero(); return }
        hero.position = p
        let tilt = (-velocity.dx / (20 * tile)).clamped(-0.3, 0.3)
        hero.update(dt: dt, tilt: tilt, rainbowMode: false)

        // Камера
        let worldW = CGFloat(BlockWorldData.width) * tile
        let worldH = CGFloat(BlockWorldData.height) * tile
        var target = CGPoint(x: p.x, y: p.y + size.height * 0.1)
        target.x = target.x.clamped(size.width / 2, max(size.width / 2, worldW - size.width / 2))
        target.y = target.y.clamped(size.height / 2, max(size.height / 2, worldH + size.height * 0.2))
        cam.position = cam.position.lerp(to: target, min(1, d * 6))

        // День и ночь (полный цикл — 4 минуты)
        dayTime = (dayTime + d / 240).truncatingRemainder(dividingBy: 1)
        let night = (0.5 - 0.5 * cos(dayTime * 2 * .pi))
        let darkness = ((night - 0.55) / 0.35).clamped(0, 1)
        nightOverlay.alpha = darkness * 0.55
        backgroundColor = SKColor(hex: 0x8ED8FF).mixed(with: SKColor(hex: 0x120B33), darkness)
        for star in stars { star.alpha = darkness * 0.9 }

        autosave += dt
        if autosave > 10 {
            autosave = 0
            persist()
        }
    }

    // MARK: Сохранение

    override func persist() {
        world.save()
        var dict: [String: Int] = [:]
        for (b, n) in inventory { dict[String(b.rawValue)] = n }
        UserDefaults.standard.set(dict, forKey: BlockWorldScene.inventoryKey)
    }

    private func loadInventory() {
        guard let dict = UserDefaults.standard.dictionary(forKey: BlockWorldScene.inventoryKey) as? [String: Int] else { return }
        for (k, v) in dict {
            if let raw = UInt8(k), let b = Block(rawValue: raw) { inventory[b] = v }
        }
    }
}
