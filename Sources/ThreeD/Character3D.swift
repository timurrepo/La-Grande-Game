//
//  Character3D.swift
//  3D-персонажи из деталей: тело, голова, руки, ноги, причёски, головные уборы, аксессуары.
//  Анимации: ходьба, бег, прыжок, взмах рукой, танец, испуг. Внешность настраивается в редакторе.
//

import SceneKit
import UIKit

struct CharacterLook: Codable, Equatable {
    var skin: Int = 1
    var shirt: Int = 0
    var pants: Int = 0
    var shoes: Int = 0
    var hair: Int = 1
    var hairColor: Int = 0
    var hat: Int = 0
    var accessory: Int = 0
    var height: Float = 1
    var build: Float = 1
    var name: String = "Игрок"

    static let skins: [UInt32] = [0xFFE0C8, 0xF2C29A, 0xD99C6E, 0xA8693F, 0x6E4126, 0x8FD3A0, 0xA8C8FF]
    static let clothes: [UInt32] = [0x2E3550, 0xD8344A, 0x3A8CFF, 0x2EAA6A, 0xF4C430, 0xF4F4F4, 0x1A1A1E, 0x8A5CFF, 0xFF7A2E, 0x6B4A2B]
    static let hairColors: [UInt32] = [0x2A1A10, 0x6B3E1E, 0xE8C070, 0xD84A2B, 0xF4F4F4, 0x3A8CFF, 0xFF5FA8, 0x7DF2C8]
    static let hairNames = ["Нет", "Короткие", "Ирокез", "Длинные", "Хвост", "Кудри"]
    static let hatNames = ["Нет", "Кепка", "Шапка", "Корона", "Наушники", "Цилиндр", "Каска"]
    static let accessoryNames = ["Нет", "Очки", "Рюкзак", "Шарф", "Маска-панда", "Плащ"]

    static func random(seed: Int) -> CharacterLook {
        var rng = SeededRandom(seed: UInt64(seed) &* 131 &+ 7)
        var l = CharacterLook()
        l.skin = Int(rng.next() % UInt64(skins.count - 2))
        l.shirt = Int(rng.next() % UInt64(clothes.count))
        l.pants = Int(rng.next() % UInt64(clothes.count))
        l.shoes = Int(rng.next() % UInt64(clothes.count))
        l.hair = Int(rng.next() % UInt64(hairNames.count))
        l.hairColor = Int(rng.next() % 5)
        l.hat = rng.next() % 4 == 0 ? Int(1 + rng.next() % 2) : 0
        l.accessory = rng.next() % 5 == 0 ? Int(1 + rng.next() % 3) : 0
        l.height = 0.9 + Float(rng.next() % 20) / 100
        l.build = 0.9 + Float(rng.next() % 25) / 100
        return l
    }

    // MARK: Сохранение образа игрока

    static var player: CharacterLook {
        get {
            guard let d = UserDefaults.standard.data(forKey: "lumi3.look"),
                  let l = try? JSONDecoder().decode(CharacterLook.self, from: d) else {
                var fresh = CharacterLook.random(seed: Int.random(in: 0...999_999))
                fresh.name = "Игрок"
                if let d = try? JSONEncoder().encode(fresh) { UserDefaults.standard.set(d, forKey: "lumi3.look") }
                return fresh
            }
            return l
        }
        set {
            if let d = try? JSONEncoder().encode(newValue) { UserDefaults.standard.set(d, forKey: "lumi3.look") }
        }
    }
}

final class Character3D {
    let node = SCNNode()
    private let body = SCNNode()
    private let hips = SCNNode()
    private let torso = SCNNode()
    private let head = SCNNode()
    private let armL = SCNNode()
    private let armR = SCNNode()
    private let legL = SCNNode()
    private let legR = SCNNode()
    private var phase: Float = 0
    private(set) var look: CharacterLook
    private var waveTimer: Float = 0
    private var danceTimer: Float = 0
    private var scareTimer: Float = 0
    var isDancing = false

    init(look: CharacterLook) {
        self.look = look
        node.addChildNode(body)
        build()
    }

    func apply(_ newLook: CharacterLook) {
        look = newLook
        for n in [body] { n.childNodes.forEach { $0.removeFromParentNode() } }
        for n in [hips, torso, head, armL, armR, legL, legR] {
            n.childNodes.forEach { $0.removeFromParentNode() }
            n.removeFromParentNode()
            n.transform = SCNMatrix4Identity
        }
        build()
    }

    private func m(_ hex: UInt32) -> SCNMaterial { Mat.color(hex, rough: 0.75) }

    private func build() {
        let l = look
        let skin = m(CharacterLook.skins[l.skin % CharacterLook.skins.count])
        let shirt = m(CharacterLook.clothes[l.shirt % CharacterLook.clothes.count])
        let pants = m(CharacterLook.clothes[l.pants % CharacterLook.clothes.count])
        let shoes = m(CharacterLook.clothes[l.shoes % CharacterLook.clothes.count])
        let hairM = m(CharacterLook.hairColors[l.hairColor % CharacterLook.hairColors.count])
        let w = CGFloat(l.build)
        body.scale = SCNVector3(1, l.height, 1)

        hips.position = SCNVector3(0, 0.92, 0)
        body.addChildNode(hips)

        // Ноги (вращаются в бедре)
        for (leg, side) in [(legL, -1.0), (legR, 1.0)] as [(SCNNode, Float)] {
            leg.position = SCNVector3(side * 0.12 * Float(w), 0.92, 0)
            let thigh = Parts.capsule(0.09 * w, 0.85, pants)
            thigh.position = SCNVector3(0, -0.42, 0)
            leg.addChildNode(thigh)
            let shoe = Parts.box(0.17 * w, 0.1, 0.28, shoes, chamfer: 0.04)
            shoe.position = SCNVector3(0, -0.86, 0.05)
            leg.addChildNode(shoe)
            body.addChildNode(leg)
        }

        torso.position = SCNVector3(0, 1.22, 0)
        let chest = Parts.box(0.46 * w, 0.62, 0.26 * w, shirt, chamfer: 0.08)
        torso.addChildNode(chest)
        body.addChildNode(torso)

        // Руки (вращаются в плече)
        for (arm, side) in [(armL, -1.0), (armR, 1.0)] as [(SCNNode, Float)] {
            arm.position = SCNVector3(side * (0.3 * Float(w)), 1.47, 0)
            let sleeve = Parts.capsule(0.075 * w, 0.42, shirt)
            sleeve.position = SCNVector3(0, -0.18, 0)
            arm.addChildNode(sleeve)
            let hand = Parts.capsule(0.065, 0.36, skin)
            hand.position = SCNVector3(0, -0.47, 0)
            arm.addChildNode(hand)
            body.addChildNode(arm)
        }

        head.position = SCNVector3(0, 1.72, 0)
        let neck = Parts.cyl(0.06, 0.12, skin)
        neck.position = SCNVector3(0, -0.12, 0)
        head.addChildNode(neck)
        let skull = Parts.box(0.32, 0.34, 0.3, skin, chamfer: 0.12)
        skull.position = SCNVector3(0, 0.08, 0)
        head.addChildNode(skull)
        for side in [-1.0, 1.0] as [Float] {
            let eye = Parts.sphere(0.035, Mat.color(0x1A1A22, rough: 0.2))
            eye.position = SCNVector3(side * 0.07, 0.11, 0.15)
            head.addChildNode(eye)
        }
        let mouth = Parts.box(0.09, 0.015, 0.01, Mat.color(0x8A3A3A))
        mouth.position = SCNVector3(0, 0.0, 0.151)
        head.addChildNode(mouth)

        // Причёска
        switch l.hair {
        case 1:
            let cap = Parts.box(0.34, 0.1, 0.32, hairM, chamfer: 0.05)
            cap.position = SCNVector3(0, 0.25, -0.01)
            head.addChildNode(cap)
        case 2:
            let mohawk = Parts.box(0.06, 0.18, 0.3, hairM, chamfer: 0.02)
            mohawk.position = SCNVector3(0, 0.32, 0)
            head.addChildNode(mohawk)
        case 3:
            let top = Parts.box(0.35, 0.1, 0.33, hairM, chamfer: 0.05)
            top.position = SCNVector3(0, 0.25, -0.01)
            head.addChildNode(top)
            let back = Parts.box(0.36, 0.42, 0.08, hairM, chamfer: 0.03)
            back.position = SCNVector3(0, 0.02, -0.17)
            head.addChildNode(back)
        case 4:
            let top = Parts.box(0.34, 0.1, 0.32, hairM, chamfer: 0.05)
            top.position = SCNVector3(0, 0.25, -0.01)
            head.addChildNode(top)
            let tail = Parts.capsule(0.05, 0.3, hairM)
            tail.position = SCNVector3(0, 0.05, -0.22)
            tail.eulerAngles.x = 0.4
            head.addChildNode(tail)
        case 5:
            for i in 0..<7 {
                let curl = Parts.sphere(0.08, hairM)
                let a = Float(i) / 7 * 2 * .pi
                curl.position = SCNVector3(cos(a) * 0.13, 0.26, sin(a) * 0.12)
                head.addChildNode(curl)
            }
        default:
            break
        }

        // Головной убор
        switch l.hat {
        case 1:
            let capTop = Parts.box(0.36, 0.1, 0.34, shirt, chamfer: 0.05)
            capTop.position = SCNVector3(0, 0.3, 0)
            head.addChildNode(capTop)
            let visor = Parts.box(0.3, 0.02, 0.16, shirt)
            visor.position = SCNVector3(0, 0.26, 0.22)
            head.addChildNode(visor)
        case 2:
            let beanie = Parts.sphere(0.2, m(0xD8344A))
            beanie.scale = SCNVector3(1, 0.7, 1)
            beanie.position = SCNVector3(0, 0.27, 0)
            head.addChildNode(beanie)
        case 3:
            let crown = Parts.cyl(0.15, 0.12, Mat.color(0xFFD23C, rough: 0.3, metal: 0.9))
            crown.position = SCNVector3(0, 0.36, 0)
            head.addChildNode(crown)
        case 4:
            let band = Parts.box(0.38, 0.04, 0.05, m(0x1A1A1E))
            band.position = SCNVector3(0, 0.3, 0)
            head.addChildNode(band)
            for side in [-1.0, 1.0] as [Float] {
                let cup = Parts.cyl(0.07, 0.06, m(0x8A5CFF))
                cup.eulerAngles.z = .pi / 2
                cup.position = SCNVector3(side * 0.18, 0.1, 0)
                head.addChildNode(cup)
            }
        case 5:
            let brim = Parts.cyl(0.24, 0.02, m(0x1A1A1E))
            brim.position = SCNVector3(0, 0.27, 0)
            head.addChildNode(brim)
            let top = Parts.cyl(0.15, 0.26, m(0x1A1A1E))
            top.position = SCNVector3(0, 0.4, 0)
            head.addChildNode(top)
        case 6:
            let helmet = Parts.sphere(0.21, m(0xF4C430))
            helmet.scale = SCNVector3(1, 0.75, 1.05)
            helmet.position = SCNVector3(0, 0.24, 0)
            head.addChildNode(helmet)
        default:
            break
        }

        // Аксессуары
        switch l.accessory {
        case 1:
            let glasses = Parts.box(0.3, 0.06, 0.02, Mat.color(0x111111, rough: 0.1))
            glasses.position = SCNVector3(0, 0.11, 0.16)
            head.addChildNode(glasses)
        case 2:
            let bag = Parts.box(0.34, 0.4, 0.16, m(0xFF7A2E), chamfer: 0.05)
            bag.position = SCNVector3(0, 0, -0.2)
            torso.addChildNode(bag)
        case 3:
            let scarf = Parts.cyl(0.13, 0.08, m(0xD8344A))
            scarf.position = SCNVector3(0, -0.13, 0)
            head.addChildNode(scarf)
        case 4:
            for side in [-1.0, 1.0] as [Float] {
                let patch = Parts.sphere(0.05, m(0x111111))
                patch.scale = SCNVector3(1, 1.2, 0.3)
                patch.position = SCNVector3(side * 0.07, 0.11, 0.145)
                head.addChildNode(patch)
                let ear = Parts.sphere(0.06, m(0x111111))
                ear.position = SCNVector3(side * 0.16, 0.27, 0)
                head.addChildNode(ear)
            }
        case 5:
            let cape = Parts.box(0.5, 0.8, 0.03, m(0xD8344A))
            cape.position = SCNVector3(0, -0.15, -0.16)
            torso.addChildNode(cape)
        default:
            break
        }
        body.addChildNode(head)
    }

    // MARK: Анимации

    func wave() { waveTimer = 1.2 }
    func scare() { scareTimer = 0.6 }

    /// speed: 0 — стоит, 1 — идёт, 2 — бежит.
    func animate(dt: Float, speed: Float, airborne: Bool) {
        phase += dt * (4 + speed * 4) * (speed > 0.05 ? 1 : 0)
        waveTimer = max(0, waveTimer - dt)
        scareTimer = max(0, scareTimer - dt)

        if isDancing {
            danceTimer += dt
            let t = danceTimer
            body.position.y = abs(sin(t * 6)) * 0.12
            armL.eulerAngles = SCNVector3(-2.6 + sin(t * 6) * 0.4, 0, -0.3)
            armR.eulerAngles = SCNVector3(-2.6 - sin(t * 6) * 0.4, 0, 0.3)
            legL.eulerAngles.x = sin(t * 6) * 0.3
            legR.eulerAngles.x = -sin(t * 6) * 0.3
            body.eulerAngles.y = sin(t * 2) * 0.6
            head.eulerAngles.z = sin(t * 6) * 0.15
            return
        }
        body.eulerAngles.y = 0
        head.eulerAngles.z = 0

        if airborne {
            legL.eulerAngles.x = -0.5
            legR.eulerAngles.x = 0.3
            armL.eulerAngles = SCNVector3(-2.4, 0, -0.3)
            armR.eulerAngles = SCNVector3(-2.4, 0, 0.3)
            body.position.y = 0
            return
        }
        let swing = speed > 0.05 ? sin(phase) * min(0.9, 0.45 * speed + 0.2) : 0
        legL.eulerAngles.x = swing
        legR.eulerAngles.x = -swing
        armL.eulerAngles = SCNVector3(-swing * 0.8, 0, -0.08)
        armR.eulerAngles = SCNVector3(swing * 0.8, 0, 0.08)
        body.position.y = speed > 0.05 ? abs(cos(phase)) * 0.05 * speed : 0
        torso.eulerAngles.x = speed > 1.5 ? 0.15 : 0

        if waveTimer > 0 {
            armR.eulerAngles = SCNVector3(-2.8, 0, 0.3 + sin(waveTimer * 12) * 0.4)
        }
        if scareTimer > 0 {
            armL.eulerAngles = SCNVector3(-3, 0, -0.5)
            armR.eulerAngles = SCNVector3(-3, 0, 0.5)
            body.position.y = 0.15
        }
    }

    /// Шаг пришёлся на землю (для звуков шагов).
    var stepTick: Bool {
        let s = sin(phase)
        defer { lastStepSign = s >= 0 }
        return (s >= 0) != lastStepSign
    }

    private var lastStepSign = true
}
