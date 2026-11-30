//
//  City3D.swift
//  Сборка 3D-города «Гранде-Сити»: районы, дороги, небоскрёбы, дома, магазины,
//  парки, порт, фонари, интерактивные и разрушаемые объекты, интерьеры и секретные места.
//

import SceneKit
import UIKit

enum District: Int {
    case downtown, midtown, park, docks, hills

    var title: String {
        switch self {
        case .downtown: return "Даунтаун"
        case .midtown: return "Мидтаун"
        case .park: return "Сентрал-парк"
        case .docks: return "Порт Гранде"
        case .hills: return "Виста-Хиллз"
        }
    }

    var music: MusicTrack {
        switch self {
        case .downtown: return .downtown
        case .midtown: return .downtown
        case .park: return .park
        case .docks: return .docks
        case .hills: return .hills
        }
    }

    var ambience: String {
        switch self {
        case .park, .hills: return "park"
        case .docks: return "docks"
        default: return "city"
        }
    }

    var surface: Surface {
        switch self {
        case .park, .hills: return .grass
        case .docks: return .wood
        default: return .asphalt
        }
    }
}

struct Box2D {
    let minX: Float, minZ: Float, maxX: Float, maxZ: Float
    func contains(_ x: Float, _ z: Float, pad: Float = 0) -> Bool {
        x > minX - pad && x < maxX + pad && z > minZ - pad && z < maxZ + pad
    }
}

/// Интерактивный объект: можно сбить, пнуть, разбить.
final class Prop {
    enum Kind { case crate, cone, bin, hydrant, bench, barrel }
    let kind: Kind
    let node: SCNNode
    let home: SCNVector3
    var velocity = SCNVector3Zero
    var spin = SCNVector3Zero
    var broken = false
    var respawn: Float = 0
    var resting = true

    init(kind: Kind, node: SCNNode, home: SCNVector3) {
        self.kind = kind
        self.node = node
        self.home = home
    }

    var breakable: Bool { kind == .crate || kind == .barrel || kind == .bin }
}

/// Вход в здание.
struct Door {
    enum Place { case shop, cafe, arcade, secretClub }
    let place: Place
    let position: SCNVector3
    let title: String
}

/// Секретное место — портал.
struct SecretSpot {
    let id: Int
    let name: String
    let entry: SCNVector3
    let destination: SCNVector3
}

final class CityWorld {
    let root = SCNNode()
    let blocks = 7
    let block: Float = 36
    let road: Float = 12
    var pitch: Float { block + road }
    var mapSize: Float { Float(blocks) * pitch + road }

    private(set) var obstacles: [Box2D] = []
    private(set) var props: [Prop] = []
    private(set) var doors: [Door] = []
    private(set) var secrets: [SecretSpot] = []
    private(set) var lampPositions: [SCNVector3] = []
    private(set) var sidewalkLoops: [(Float, Float, Float, Float)] = []
    private(set) var landmarks: [(String, SCNVector3)] = []
    private(set) var plazas: [SCNVector3] = []
    let lampGlow = Mat.nightGlow(0xFFE6A8)
    let neonGlowA = Mat.nightGlow(0xFF4FD8)
    let neonGlowB = Mat.nightGlow(0x4FF0FF)

    /// Интерьеры и секреты строятся вдали от города.
    let interiorOrigin = SCNVector3(-400, 0, 0)

    func roadCenter(_ i: Int) -> Float { Float(i) * pitch + road / 2 }

    func district(at p: SCNVector3) -> District {
        if p.x < -100 { return .midtown }
        let bx = Int((p.x - road) / pitch)
        let bz = Int((p.z - road) / pitch)
        return district(bx: bx, bz: bz)
    }

    func district(bx: Int, bz: Int) -> District {
        if bx >= 5 { return .docks }
        if bx <= 1 && bz >= 4 { return .park }
        if bz <= 1 { return .hills }
        if (2...4).contains(bx) && (2...4).contains(bz) { return .downtown }
        return .midtown
    }

    // MARK: - Сборка

    func build() {
        var rng = SeededRandom(seed: 777_2026)
        let m = mapSize

        let ground = Parts.box(CGFloat(m + 200), 1, CGFloat(m + 200), Mat.groundTexture(0x4E8A5A, noise: 0x3F7A4A))
        ground.position = SCNVector3(m / 2, -0.5, m / 2)
        (ground.geometry?.firstMaterial)?.diffuse.contentsTransform = SCNMatrix4MakeScale(60, 60, 1)
        root.addChildNode(ground)

        // Море у порта
        let sea = Parts.box(300, 0.4, CGFloat(m + 200), Mat.color(0x1E6FB8, rough: 0.1, metal: 0.2))
        sea.position = SCNVector3(m + 150, -0.3, m / 2)
        root.addChildNode(sea)
        obstacles.append(Box2D(minX: m, minZ: -100, maxX: m + 300, maxZ: m + 100))

        // Дороги
        let asphalt = Mat.groundTexture(0x34343C, noise: 0x2A2A30)
        let lineMat = Mat.color(0xF4E07A, rough: 0.5)
        for i in 0...blocks {
            let c = roadCenter(i)
            let v = Parts.box(CGFloat(road), 0.05, CGFloat(m), asphalt)
            v.position = SCNVector3(c, 0.02, m / 2)
            root.addChildNode(v)
            let h = Parts.box(CGFloat(m), 0.05, CGFloat(road), asphalt)
            h.position = SCNVector3(m / 2, 0.021, c)
            root.addChildNode(h)
            let dashes = SCNNode()
            var t: Float = 2
            while t < m {
                let d1 = Parts.box(0.25, 0.02, 2.5, lineMat)
                d1.position = SCNVector3(c, 0.06, t)
                dashes.addChildNode(d1)
                let d2 = Parts.box(2.5, 0.02, 0.25, lineMat)
                d2.position = SCNVector3(t, 0.06, c)
                dashes.addChildNode(d2)
                t += 6
            }
            root.addChildNode(dashes.flattenedClone())
        }

        // Кварталы
        for bx in 0..<blocks {
            for bz in 0..<blocks {
                let x0 = Float(bx) * pitch + road
                let z0 = Float(bz) * pitch + road
                buildBlock(bx: bx, bz: bz, x0: x0, z0: z0, rng: &rng)
            }
        }
        // Граница карты
        obstacles.append(Box2D(minX: -50, minZ: -50, maxX: 0, maxZ: m + 50))
        obstacles.append(Box2D(minX: -50, minZ: -50, maxX: m + 50, maxZ: 0))
        obstacles.append(Box2D(minX: -50, minZ: m, maxX: m + 50, maxZ: m + 50))

        buildInteriors()
        buildSecrets()
    }

    private func sidewalk(_ x0: Float, _ z0: Float, color: UInt32) {
        let walk = Parts.box(CGFloat(block), 0.2, CGFloat(block), Mat.groundTexture(color, noise: 0x9A96AA, lines: true))
        walk.position = SCNVector3(x0 + block / 2, 0.1, z0 + block / 2)
        (walk.geometry?.firstMaterial)?.diffuse.contentsTransform = SCNMatrix4MakeScale(9, 9, 1)
        root.addChildNode(walk)
        sidewalkLoops.append((x0 + 1.5, z0 + 1.5, x0 + block - 1.5, z0 + block - 1.5))
    }

    private func buildBlock(bx: Int, bz: Int, x0: Float, z0: Float, rng: inout SeededRandom) {
        let d = district(bx: bx, bz: bz)
        let cx = x0 + block / 2
        let cz = z0 + block / 2
        switch d {
        case .park:
            let grass = Parts.box(CGFloat(block), 0.15, CGFloat(block), Mat.groundTexture(0x5FBF6A, noise: 0x4FAF5A))
            grass.position = SCNVector3(cx, 0.08, cz)
            root.addChildNode(grass)
            sidewalkLoops.append((x0 + 2, z0 + 2, x0 + block - 2, z0 + block - 2))
            let trees = SCNNode()
            for i in 0..<14 {
                let tree = Parts.tree(seed: Int(rng.next() % 9) + i)
                let tx = x0 + 3 + Float(rng.next() % 100) / 100 * (block - 6)
                let tz = z0 + 3 + Float(rng.next() % 100) / 100 * (block - 6)
                if abs(tx - cx) < 7 && abs(tz - cz) < 7 { continue }
                tree.position = SCNVector3(tx, 0, tz)
                tree.scale = SCNVector3(1, 0.8 + Float(rng.next() % 50) / 100, 1)
                trees.addChildNode(tree)
                obstacles.append(Box2D(minX: tx - 0.4, minZ: tz - 0.4, maxX: tx + 0.4, maxZ: tz + 0.4))
            }
            root.addChildNode(trees.flattenedClone())
            let pond = Parts.cyl(5, 0.1, Mat.color(0x3A8CFF, rough: 0.05, metal: 0.3))
            pond.position = SCNVector3(cx, 0.18, cz)
            root.addChildNode(pond)
            for i in 0..<3 {
                let bench = Parts.box(1.6, 0.45, 0.5, Mat.color(0x8B5A2B))
                let a = Float(i) * 2.1
                let pos = SCNVector3(cx + cos(a) * 7, 0.4, cz + sin(a) * 7)
                bench.position = pos
                root.addChildNode(bench)
                props.append(Prop(kind: .bench, node: bench, home: pos))
            }
            landmarks.append(("Пруд Сентрал-парка", SCNVector3(cx, 0, cz)))
            plazas.append(SCNVector3(cx + 8, 0, cz))

        case .downtown:
            sidewalk(x0, z0, color: 0xB8B4C8)
            let towers = 1 + Int(rng.next() % 2)
            let palette: [(UInt32, UInt32)] = [(0x2E3550, 0x9FDBFF), (0x3A2E5C, 0xFFD66B), (0x1E2A3A, 0x7DF2C8), (0x4A3050, 0xFF9ACB)]
            for i in 0..<towers {
                let w: Float = towers == 1 ? 24 : 14
                let h = Float(40 + rng.next() % 60)
                let bx0 = towers == 1 ? cx : x0 + 9 + Float(i) * 18
                let pal = palette[Int(rng.next() % UInt64(palette.count))]
                let mat = Mat.facade(base: pal.0, window: pal.1, seed: Int(rng.next() % 6))
                let tower = Parts.box(CGFloat(w), CGFloat(h), CGFloat(w), mat)
                (tower.geometry?.firstMaterial)?.diffuse.contentsTransform = SCNMatrix4MakeScale(Float(w / 8).rounded(), Float(h / 16).rounded(), 1)
                tower.geometry?.firstMaterial?.emission.contentsTransform = SCNMatrix4MakeScale(Float(w / 8).rounded(), Float(h / 16).rounded(), 1)
                tower.position = SCNVector3(bx0, h / 2, cz)
                root.addChildNode(tower)
                let roofLight = Parts.sphere(0.4, Mat.glow(0xFF3B3B))
                roofLight.position = SCNVector3(bx0, h + 0.5, cz)
                root.addChildNode(roofLight)
                obstacles.append(Box2D(minX: bx0 - w / 2, minZ: cz - w / 2, maxX: bx0 + w / 2, maxZ: cz + w / 2))
                if i == 0 && bx == 3 && bz == 3 {
                    landmarks.append(("Башня Гранде", SCNVector3(bx0, 0, cz)))
                    secretRoofHeight = h
                    secretRoofCenter = SCNVector3(bx0, h, cz)
                }
            }
            addStreetProps(x0: x0, z0: z0, rng: &rng)

        case .midtown:
            sidewalk(x0, z0, color: 0xC8C0B4)
            let signs = ["КАФЕ", "PIZZA", "ТЕХНО", "КИНО", "ОДЕЖДА", "АПТЕКА", "ГЕЙМЫ", "КНИГИ", "СУШИ", "БАРБЕР"]
            let colors: [UInt32] = [0xC44B4B, 0x4B9AC4, 0xC4884B, 0x4BC48A, 0x8A4BC4, 0xD8C8B8]
            for i in 0..<2 {
                let w: Float = 14
                let h = Float(10 + rng.next() % 14)
                let bx0 = x0 + 9 + Float(i) * 18
                let base = colors[Int(rng.next() % UInt64(colors.count))]
                let mat = Mat.facade(base: base, window: 0xFFE6A8, seed: Int(rng.next() % 6) + 10)
                let shop = Parts.box(CGFloat(w), CGFloat(h), CGFloat(w), mat)
                shop.geometry?.firstMaterial?.diffuse.contentsTransform = SCNMatrix4MakeScale(2, Float(h / 8).rounded(), 1)
                shop.geometry?.firstMaterial?.emission.contentsTransform = SCNMatrix4MakeScale(2, Float(h / 8).rounded(), 1)
                shop.position = SCNVector3(bx0, h / 2, cz)
                root.addChildNode(shop)
                obstacles.append(Box2D(minX: bx0 - w / 2, minZ: cz - w / 2, maxX: bx0 + w / 2, maxZ: cz + w / 2))
                let sign = Parts.text(signs[Int(rng.next() % UInt64(signs.count))], size: 1.2, i % 2 == 0 ? neonGlowA : neonGlowB)
                sign.position = SCNVector3(bx0, h * 0.35, cz + w / 2 + 0.15)
                root.addChildNode(sign)
                let awning = Parts.box(CGFloat(w - 2), 0.15, 1.6, Mat.color(colors[i % colors.count]))
                awning.position = SCNVector3(bx0, 3.2, cz + w / 2 + 0.8)
                root.addChildNode(awning)
            }
            addStreetProps(x0: x0, z0: z0, rng: &rng)
            // Особые двери
            let place: Door.Place?
            switch (bx, bz) {
            case (1, 2): place = .shop
            case (5 - 1, 5): place = .cafe
            case (1, 3): place = .arcade
            default: place = nil
            }
            if let p = place {
                let doorPos = SCNVector3(x0 + 9, 0, cz + 7.2)
                let title: String
                switch p {
                case .shop: title = "Бутик «DRIP»"
                case .cafe: title = "Кафе «Полночь»"
                case .arcade: title = "Аркада «Пиксель»"
                case .secretClub: title = "Клуб"
                }
                let doorNode = Parts.box(2, 3, 0.2, Mat.glow(0xFFD23C))
                doorNode.position = SCNVector3(doorPos.x, 1.5, doorPos.z - 0.05)
                root.addChildNode(doorNode)
                doors.append(Door(place: p, position: SCNVector3(doorPos.x, 0, doorPos.z + 1.2), title: title))
            }

        case .hills:
            let lawn = Parts.box(CGFloat(block), 0.15, CGFloat(block), Mat.groundTexture(0x6BC46A, noise: 0x5AB45A))
            lawn.position = SCNVector3(cx, 0.08, cz)
            root.addChildNode(lawn)
            sidewalkLoops.append((x0 + 2, z0 + 2, x0 + block - 2, z0 + block - 2))
            let wallColors: [UInt32] = [0xF4E8D8, 0xD8E8F4, 0xF4D8E0, 0xE0F4D8, 0xF4F0C8]
            let roofColors: [UInt32] = [0xB5523B, 0x3A4A6B, 0x6B4A2B, 0x2E6B4A]
            for i in 0..<4 {
                let hx = x0 + 9 + Float(i % 2) * 18
                let hz = z0 + 9 + Float(i / 2) * 18
                let house = SCNNode()
                let walls = Parts.box(8, 4, 7, Mat.color(wallColors[Int(rng.next() % UInt64(wallColors.count))]))
                walls.position = SCNVector3(0, 2, 0)
                house.addChildNode(walls)
                let roof = Parts.pyramid(9, 3, 8, Mat.color(roofColors[Int(rng.next() % UInt64(roofColors.count))]))
                roof.position = SCNVector3(0, 4, 0)
                house.addChildNode(roof)
                let door = Parts.box(1.2, 2.2, 0.1, Mat.color(0x6B4A2B))
                door.position = SCNVector3(0, 1.1, 3.55)
                house.addChildNode(door)
                for side in [-1.0, 1.0] as [Float] {
                    let win = Parts.box(1.2, 1.2, 0.1, lampGlow)
                    win.position = SCNVector3(side * 2.5, 2.4, 3.55)
                    house.addChildNode(win)
                }
                house.position = SCNVector3(hx, 0, hz)
                root.addChildNode(house)
                obstacles.append(Box2D(minX: hx - 4, minZ: hz - 3.5, maxX: hx + 4, maxZ: hz + 3.5))
                let tree = Parts.tree(seed: i + bx, autumn: bz == 0)
                tree.position = SCNVector3(hx + 5.5, 0, hz + 4)
                root.addChildNode(tree)
            }

        case .docks:
            let deck = Parts.box(CGFloat(block), 0.3, CGFloat(block), Mat.groundTexture(0x8A6A4A, noise: 0x6A4A2A, lines: true))
            deck.position = SCNVector3(cx, 0.15, cz)
            (deck.geometry?.firstMaterial)?.diffuse.contentsTransform = SCNMatrix4MakeScale(8, 8, 1)
            root.addChildNode(deck)
            sidewalkLoops.append((x0 + 2, z0 + 2, x0 + block - 2, z0 + block - 2))
            let containerColors: [UInt32] = [0xD8344A, 0x3A8CFF, 0x2EAA6A, 0xF4C430, 0xFF7A2E]
            let stack = SCNNode()
            for i in 0..<5 {
                let c = Parts.box(6, 2.6, 2.6, Mat.color(containerColors[Int(rng.next() % 5)], rough: 0.5, metal: 0.6))
                let px = x0 + 6 + Float(i % 3) * 8
                let pz = z0 + 6 + Float(i / 3) * 10
                let layers = 1 + Int(rng.next() % 3)
                for l in 0..<layers {
                    let copy = c.clone()
                    copy.position = SCNVector3(px, 1.3 + Float(l) * 2.6, pz)
                    stack.addChildNode(copy)
                }
                obstacles.append(Box2D(minX: px - 3, minZ: pz - 1.3, maxX: px + 3, maxZ: pz + 1.3))
            }
            root.addChildNode(stack.flattenedClone())
            if bz == 3 {
                let crane = SCNNode()
                let mast = Parts.box(1, 26, 1, Mat.color(0xF4C430, rough: 0.4, metal: 0.7))
                mast.position = SCNVector3(0, 13, 0)
                crane.addChildNode(mast)
                let arm = Parts.box(18, 0.8, 0.8, Mat.color(0xF4C430, rough: 0.4, metal: 0.7))
                arm.position = SCNVector3(6, 25, 0)
                crane.addChildNode(arm)
                crane.position = SCNVector3(x0 + 28, 0, z0 + 28)
                root.addChildNode(crane)
                obstacles.append(Box2D(minX: x0 + 27, minZ: z0 + 27, maxX: x0 + 29, maxZ: z0 + 29))
                landmarks.append(("Портовый кран", crane.position))
                crane.runAction(.repeatForever(.sequence([.rotateBy(x: 0, y: 1.2, z: 0, duration: 6), .rotateBy(x: 0, y: -1.2, z: 0, duration: 6)])))
            }
            for _ in 0..<3 {
                let px = x0 + 4 + Float(rng.next() % 28)
                let pz = z0 + 30 + Float(rng.next() % 4)
                let barrel = Parts.cyl(0.45, 1.1, Mat.color(0x2E6BFF, rough: 0.5, metal: 0.5))
                barrel.position = SCNVector3(px, 0.85, pz)
                root.addChildNode(barrel)
                props.append(Prop(kind: .barrel, node: barrel, home: barrel.position))
            }
        }

        // Фонари вдоль дорог
        if d != .park || bx % 2 == 0 {
            for corner in [(x0 + 0.8, z0 + 0.8), (x0 + block - 0.8, z0 + block - 0.8)] {
                let lamp = Parts.streetLamp(glow: lampGlow)
                lamp.position = SCNVector3(corner.0, 0, corner.1)
                root.addChildNode(lamp)
                lampPositions.append(SCNVector3(corner.0 + 0.4, 4.3, corner.1))
            }
        }
    }

    private func addStreetProps(x0: Float, z0: Float, rng: inout SeededRandom) {
        let spots: [(Float, Float)] = [(x0 + 2, z0 + 6), (x0 + block - 2, z0 + 20), (x0 + 14, z0 + 2), (x0 + 30, z0 + block - 2)]
        for (i, s) in spots.enumerated() where rng.next() % 100 < 70 {
            let kind: Prop.Kind = [.crate, .cone, .bin, .hydrant][i % 4]
            let node: SCNNode
            switch kind {
            case .crate: node = Parts.box(1, 1, 1, Mat.color(0xA87A40))
            case .cone: node = Parts.cone(0.3, 0.8, Mat.color(0xFF7A2E))
            case .bin: node = Parts.cyl(0.35, 1, Mat.color(0x2EAA6A, rough: 0.5, metal: 0.4))
            default: node = Parts.cyl(0.18, 0.7, Mat.color(0xD8344A, rough: 0.5, metal: 0.4))
            }
            let y: Float = kind == .crate ? 0.7 : (kind == .bin ? 0.7 : 0.55)
            node.position = SCNVector3(s.0, y, s.1)
            root.addChildNode(node)
            props.append(Prop(kind: kind, node: node, home: node.position))
        }
    }

    // MARK: - Интерьеры и секреты

    private var secretRoofHeight: Float = 60
    private var secretRoofCenter = SCNVector3(180, 60, 180)

    func interiorPosition(_ place: Door.Place) -> SCNVector3 {
        switch place {
        case .shop: return interiorOrigin + SCNVector3(0, 0, 0)
        case .cafe: return interiorOrigin + SCNVector3(0, 0, 60)
        case .arcade: return interiorOrigin + SCNVector3(0, 0, 120)
        case .secretClub: return interiorOrigin + SCNVector3(0, 0, 180)
        }
    }

    private func buildInteriors() {
        let rooms: [(Door.Place, UInt32, UInt32)] = [(.shop, 0xF4E8F4, 0xFF4FD8), (.cafe, 0x3A2A22, 0xFFB03C),
                                                     (.arcade, 0x14102A, 0x4FF0FF), (.secretClub, 0x0A0A14, 0x8A5CFF)]
        for (place, wall, neon) in rooms {
            let c = interiorPosition(place)
            let room = SCNNode()
            let floor = Parts.box(20, 0.2, 20, Mat.groundTexture(place == .cafe ? 0x8A5A3A : 0x2A2A38, noise: 0x1A1A22, lines: true))
            floor.position = SCNVector3(0, -0.1, 0)
            room.addChildNode(floor)
            let ceiling = Parts.box(20, 0.2, 20, Mat.color(wall))
            ceiling.position = SCNVector3(0, 5, 0)
            room.addChildNode(ceiling)
            for (dx, dz, w, l) in [(0.0, -10.0, 20.0, 0.4), (0.0, 10.0, 20.0, 0.4), (-10.0, 0.0, 0.4, 20.0), (10.0, 0.0, 0.4, 20.0)] as [(Float, Float, CGFloat, CGFloat)] {
                let wallNode = Parts.box(w, 5, l, Mat.color(wall))
                wallNode.position = SCNVector3(dx, 2.5, dz)
                room.addChildNode(wallNode)
            }
            let strip = Parts.box(19.5, 0.15, 0.15, Mat.glow(neon))
            strip.position = SCNVector3(0, 4.7, -9.7)
            room.addChildNode(strip)
            let light = SCNLight()
            light.type = .omni
            light.color = UIColor(rgb: neon).mixed(with: .white, 0.5)
            light.intensity = 900
            light.attenuationEndDistance = 25
            let lightNode = SCNNode()
            lightNode.light = light
            lightNode.position = SCNVector3(0, 4, 0)
            room.addChildNode(lightNode)
            switch place {
            case .shop:
                for i in 0..<4 {
                    let rack = Parts.box(3, 2, 0.6, Mat.color(0xC8C8D8, rough: 0.3, metal: 0.7))
                    rack.position = SCNVector3(-6 + Float(i) * 4, 1, -7)
                    room.addChildNode(rack)
                }
                let mirror = Parts.box(3, 3.5, 0.1, Mat.color(0xDDF4FF, rough: 0.02, metal: 1))
                mirror.position = SCNVector3(8, 2, -9.7)
                room.addChildNode(mirror)
            case .cafe:
                for i in 0..<4 {
                    let table = Parts.cyl(0.8, 1, Mat.color(0x6B4A2B))
                    table.position = SCNVector3(-6 + Float(i % 2) * 8, 0.5, -4 + Float(i / 2) * 6)
                    room.addChildNode(table)
                }
                let counter = Parts.box(8, 1.2, 1, Mat.color(0x4A2E1E))
                counter.position = SCNVector3(0, 0.6, -8)
                room.addChildNode(counter)
            case .arcade:
                for i in 0..<5 {
                    let cab = Parts.box(1.2, 2.2, 1, Mat.color(0x1A1A2E))
                    cab.position = SCNVector3(-8 + Float(i) * 4, 1.1, -8.5)
                    room.addChildNode(cab)
                    let screen = Parts.box(0.9, 0.7, 0.05, Mat.glow([0x4FF0FF, 0xFF4FD8, 0x7DF2C8, 0xFFD23C, 0x8A5CFF][i]))
                    screen.position = SCNVector3(-8 + Float(i) * 4, 1.5, -7.95)
                    room.addChildNode(screen)
                }
            case .secretClub:
                let ball = Parts.sphere(0.8, Mat.color(0xF4F4F4, rough: 0.05, metal: 1))
                ball.position = SCNVector3(0, 4, 0)
                ball.runAction(.repeatForever(.rotateBy(x: 0, y: 2, z: 0, duration: 2)))
                room.addChildNode(ball)
                for i in 0..<16 {
                    let tile = Parts.box(2.4, 0.05, 2.4, Mat.glow([0xFF4FD8, 0x4FF0FF, 0x8A5CFF, 0x7DF2C8][i % 4]))
                    tile.position = SCNVector3(-3.6 + Float(i % 4) * 2.4, 0.03, -3.6 + Float(i / 4) * 2.4)
                    tile.opacity = 0.6
                    tile.runAction(.repeatForever(.sequence([.fadeOpacity(to: 0.2, duration: 0.3 + Double(i % 3) * 0.1), .fadeOpacity(to: 0.8, duration: 0.3)])))
                    room.addChildNode(tile)
                }
            }
            room.position = c
            root.addChildNode(room)
        }
    }

    private func buildSecrets() {
        let m = mapSize
        // 1. Сад на крыше Башни Гранде
        let roof = SCNNode()
        let pad = Parts.box(14, 0.4, 14, Mat.groundTexture(0x5FBF6A, noise: 0x4FAF5A))
        roof.addChildNode(pad)
        for i in 0..<5 {
            let tree = Parts.tree(seed: i)
            tree.scale = SCNVector3(0.6, 0.6, 0.6)
            tree.position = SCNVector3(-5 + Float(i) * 2.5, 0.2, -5)
            roof.addChildNode(tree)
        }
        roof.position = secretRoofCenter + SCNVector3(0, 0.3, 0)
        root.addChildNode(roof)

        // 2. Неоновый тоннель под городом
        let tunnel = SCNNode()
        let floor = Parts.box(8, 0.2, 60, Mat.color(0x101018))
        tunnel.addChildNode(floor)
        for i in 0..<12 {
            let ring = SCNTorus(ringRadius: 4, pipeRadius: 0.12)
            ring.materials = [Mat.glow(i % 2 == 0 ? 0xFF4FD8 : 0x4FF0FF)]
            let rn = SCNNode(geometry: ring)
            rn.eulerAngles.x = .pi / 2
            rn.position = SCNVector3(0, 3, -27 + Float(i) * 5)
            tunnel.addChildNode(rn)
        }
        tunnel.position = interiorOrigin + SCNVector3(80, 0, 0)
        root.addChildNode(tunnel)

        // 3. Небесный остров
        let island = SCNNode()
        let rock = Parts.cone(9, 10, Mat.color(0x6B5A4A))
        rock.eulerAngles.x = .pi
        rock.position = SCNVector3(0, -5, 0)
        island.addChildNode(rock)
        let top = Parts.cyl(9, 0.6, Mat.groundTexture(0x6FD07A, noise: 0x5FBF6A))
        island.addChildNode(top)
        let shrine = Parts.box(2, 3, 2, Mat.glow(0xFFD23C))
        shrine.position = SCNVector3(0, 1.8, 0)
        shrine.runAction(.repeatForever(.rotateBy(x: 0, y: 1, z: 0, duration: 3)))
        island.addChildNode(shrine)
        island.position = interiorOrigin + SCNVector3(160, 80, 0)
        root.addChildNode(island)

        // 4. Заброшенный пирс
        let pier = SCNNode()
        let planks = Parts.box(6, 0.3, 40, Mat.groundTexture(0x5A4A3A, noise: 0x3A2A1A, lines: true))
        pier.addChildNode(planks)
        let lighthouse = Parts.cyl(1.5, 14, Mat.color(0xF4F4F4))
        lighthouse.position = SCNVector3(0, 7, 18)
        pier.addChildNode(lighthouse)
        let lamp = Parts.sphere(1.4, Mat.glow(0xFFE066))
        lamp.position = SCNVector3(0, 14.5, 18)
        pier.addChildNode(lamp)
        pier.position = SCNVector3(m + 40, 0.3, m / 2)
        root.addChildNode(pier)

        secrets = [
            SecretSpot(id: 0, name: "Сад на крыше Башни Гранде", entry: SCNVector3(roadCenter(3) + 3, 0, roadCenter(3) + 3),
                       destination: secretRoofCenter + SCNVector3(0, 0.5, 3)),
            SecretSpot(id: 1, name: "Неоновый тоннель", entry: SCNVector3(roadCenter(6) - 3, 0, roadCenter(1)),
                       destination: interiorOrigin + SCNVector3(80, 0.2, -25)),
            SecretSpot(id: 2, name: "Небесный остров", entry: SCNVector3(roadCenter(0) + 3, 0, roadCenter(6) - 3),
                       destination: interiorOrigin + SCNVector3(160, 80.5, 4)),
            SecretSpot(id: 3, name: "Заброшенный маяк", entry: SCNVector3(m - 4, 0, roadCenter(4)),
                       destination: SCNVector3(m + 40, 0.5, m / 2 - 15))
        ]
        // Порталы-подсказки
        for s in secrets {
            let ring = SCNTorus(ringRadius: 1.2, pipeRadius: 0.1)
            ring.materials = [Mat.glow(0x8A5CFF)]
            let n = SCNNode(geometry: ring)
            n.position = s.entry + SCNVector3(0, 1.2, 0)
            n.eulerAngles.x = .pi / 2
            n.runAction(.repeatForever(.rotateBy(x: 0, y: 0, z: 2, duration: 2)))
            n.opacity = 0.7
            root.addChildNode(n)
        }
    }

    /// Свободна ли точка (для ходьбы и машин).
    func isBlocked(_ x: Float, _ z: Float, radius: Float) -> Bool {
        if x < -100 { return false }
        return obstacles.contains { $0.contains(x, z, pad: radius) }
    }

    /// Выталкивание из препятствий. Возвращает true, если было столкновение.
    @discardableResult
    func resolve(_ p: inout SCNVector3, radius r: Float) -> Bool {
        if p.x < -100 {
            // Внутри интерьеров/секретов — простые стены вокруг комнат
            return false
        }
        var hit = false
        for b in obstacles where b.contains(p.x, p.z, pad: r) {
            hit = true
            let left = p.x - (b.minX - r), right = (b.maxX + r) - p.x
            let down = p.z - (b.minZ - r), up = (b.maxZ + r) - p.z
            let m = min(left, right, down, up)
            if m == left { p.x = b.minX - r } else if m == right { p.x = b.maxX + r } else if m == down { p.z = b.minZ - r } else { p.z = b.maxZ + r }
        }
        return hit
    }
}
