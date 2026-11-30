//
//  Vehicle3D.swift
//  Транспорт: седаны, такси, спорткары, автобусы, пикапы и патруль.
//  Колёса крутятся, фары светят ночью, у полиции мигалки.
//

import SceneKit
import UIKit

final class Car3D {
    enum Kind: CaseIterable { case sedan, taxi, sport, bus, pickup, police }

    let kind: Kind
    let node = SCNNode()
    private var wheels: [SCNNode] = []
    private var frontWheels: [SCNNode] = []
    var heading: Float = 0
    var speed: Float = 0
    var cruise: Float
    var dir = 0
    var isPlayer = false
    var isParked = false
    var spin: Float = 0
    var knock = SCNVector3Zero
    var steer: Float = 0
    var fleeing = false

    var radius: Float {
        switch kind {
        case .bus: return 2.6
        case .sport: return 1.7
        default: return 1.9
        }
    }

    var maxSpeed: Float {
        switch kind {
        case .sport: return 34
        case .bus: return 18
        case .police: return 30
        case .pickup: return 24
        default: return 26
        }
    }

    var title: String {
        switch kind {
        case .sedan: return "Седан «Комета»"
        case .taxi: return "Такси Гранде"
        case .sport: return "Спорткар «Вольт GT»"
        case .bus: return "Городской автобус"
        case .pickup: return "Пикап «Ранчо»"
        case .police: return "Патруль"
        }
    }

    init(kind: Kind, headlight: SCNMaterial) {
        self.kind = kind
        switch kind {
        case .sport: cruise = 14
        case .bus: cruise = 8
        case .police: cruise = 12
        default: cruise = Float.rand(9, 12)
        }
        build(headlight: headlight)
    }

    private func build(headlight: SCNMaterial) {
        let colors: [UInt32] = [0xD8344A, 0x3A8CFF, 0xF4F4F4, 0x2EAA6A, 0x1A1A1E, 0x8A5CFF, 0xFF7A2E, 0x9AA4B4]
        let paint: UInt32
        switch kind {
        case .taxi: paint = 0xF4C430
        case .sport: paint = [0xFF2E2E, 0x2EFFB0, 0xFFD23C][Int.random(in: 0..<3)]
        case .bus: paint = 0x2E6BFF
        case .police: paint = 0x1A2340
        default: paint = colors.randomElement() ?? 0xD8344A
        }
        let body = Mat.color(paint, rough: 0.3, metal: 0.6)
        let glass = Mat.color(0x1A2A3A, rough: 0.05, metal: 0.9)
        let length: CGFloat
        let width: CGFloat
        let height: CGFloat
        switch kind {
        case .bus: length = 9; width = 2.6; height = 3
        case .sport: length = 4.4; width = 2; height = 0.9
        case .pickup: length = 5; width = 2.1; height = 1.3
        default: length = 4.4; width = 1.9; height = 1.1
        }
        let chassis = Parts.box(width, height, length, body, chamfer: 0.25)
        chassis.position = SCNVector3(0, Float(height) / 2 + 0.45, 0)
        node.addChildNode(chassis)

        switch kind {
        case .bus:
            for i in 0..<6 {
                let win = Parts.box(width + 0.02, 0.9, 1.1, glass)
                win.position = SCNVector3(0, 2.3, -3.2 + Float(i) * 1.3)
                node.addChildNode(win)
            }
        case .pickup:
            let cabin = Parts.box(width * 0.95, 0.9, 1.8, glass, chamfer: 0.2)
            cabin.position = SCNVector3(0, Float(height) + 0.85, 0.6)
            node.addChildNode(cabin)
        default:
            let cabin = Parts.box(width * 0.9, kind == .sport ? 0.6 : 0.8, length * 0.5, glass, chamfer: 0.25)
            cabin.position = SCNVector3(0, Float(height) + (kind == .sport ? 0.7 : 0.85), Float(-length) * 0.05)
            node.addChildNode(cabin)
        }

        if kind == .taxi {
            let sign = Parts.box(0.8, 0.3, 0.3, Mat.glow(0xFFF6B0))
            sign.position = SCNVector3(0, Float(height) + 1.4, 0)
            node.addChildNode(sign)
        }
        if kind == .sport {
            let wing = Parts.box(width, 0.08, 0.4, Mat.color(0x111111))
            wing.position = SCNVector3(0, Float(height) + 0.75, Float(-length) / 2 + 0.3)
            node.addChildNode(wing)
        }
        if kind == .police {
            let bar = Parts.box(1.2, 0.2, 0.35, Mat.glow(0xFF2E4D))
            bar.position = SCNVector3(0, Float(height) + 1.35, 0)
            node.addChildNode(bar)
            let blue = Parts.box(0.6, 0.21, 0.36, Mat.glow(0x2E6BFF))
            blue.position = SCNVector3(0.3, Float(height) + 1.35, 0)
            node.addChildNode(blue)
            blue.runAction(.repeatForever(.sequence([.fadeOut(duration: 0.2), .fadeIn(duration: 0.2)])))
            let doors = Parts.box(width + 0.02, 0.4, length * 0.4, Mat.color(0xF4F4F4, rough: 0.4))
            doors.position = SCNVector3(0, Float(height) / 2 + 0.45, 0)
            node.addChildNode(doors)
        }

        for x in [-1.0, 1.0] as [Float] {
            let light = Parts.box(0.4, 0.2, 0.05, headlight)
            light.position = SCNVector3(x * Float(width) * 0.32, Float(height) * 0.6 + 0.45, Float(length) / 2 + 0.01)
            node.addChildNode(light)
            let tail = Parts.box(0.4, 0.15, 0.05, Mat.glow(0xC81E1E))
            tail.position = SCNVector3(x * Float(width) * 0.32, Float(height) * 0.6 + 0.45, Float(-length) / 2 - 0.01)
            node.addChildNode(tail)
        }

        let tire = Mat.color(0x151515, rough: 0.9)
        let axle: [Float] = kind == .bus ? [-3, 3] : [Float(-length) * 0.32, Float(length) * 0.32]
        for z in axle {
            for x in [-1.0, 1.0] as [Float] {
                let pivot = SCNNode()
                pivot.position = SCNVector3(x * Float(width) / 2, 0.45, z)
                let w = Parts.cyl(0.45, 0.35, tire)
                w.eulerAngles.z = .pi / 2
                pivot.addChildNode(w)
                let hub = Parts.cyl(0.22, 0.37, Mat.color(0xC8C8D0, rough: 0.2, metal: 1))
                hub.eulerAngles.z = .pi / 2
                pivot.addChildNode(hub)
                node.addChildNode(pivot)
                wheels.append(w)
                if z > 0 { frontWheels.append(pivot) }
            }
        }
    }

    /// Обновляет визуал: поворот кузова, вращение колёс, руль.
    func sync(dt: Float) {
        node.eulerAngles.y = heading
        let roll = speed * dt / 0.45
        for w in wheels { w.eulerAngles.x += roll }
        for f in frontWheels { f.eulerAngles.y = steer * 0.5 }
    }

    var forward: SCNVector3 { SCNVector3(sin(heading), 0, cos(heading)) }
}
