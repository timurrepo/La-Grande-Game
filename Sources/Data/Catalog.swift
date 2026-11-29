//
//  Catalog.swift
//  Скины, прокачка, значки, бонусы, неожиданные события и ежедневные задания.
//

import SpriteKit

// MARK: - Скины

enum CosmeticKind { case color, hat, trail }

enum TrailStyle { case sparks, hearts, stars, bubbles, rainbow, confetti, fire, lightning }

struct Cosmetic {
    let id: String
    let kind: CosmeticKind
    let name: String
    let price: Int
    let color: SKColor?
    let emoji: String?
    let trail: TrailStyle?
}

enum Cosmetics {
    static let defaultColor = "c.sun"
    static let defaultHat = "h.none"
    static let defaultTrail = "t.sparks"

    static let colors: [Cosmetic] = [
        Cosmetic(id: "c.sun", kind: .color, name: "Классика", price: 0, color: SKColor(hex: 0xFFD54A), emoji: nil, trail: nil),
        Cosmetic(id: "c.toxic", kind: .color, name: "Токсик", price: 150, color: SKColor(hex: 0x9BFF3C), emoji: nil, trail: nil),
        Cosmetic(id: "c.cyber", kind: .color, name: "Кибер", price: 150, color: SKColor(hex: 0x3CF2FF), emoji: nil, trail: nil),
        Cosmetic(id: "c.lava", kind: .color, name: "Лава", price: 200, color: SKColor(hex: 0xFF5A2E), emoji: nil, trail: nil),
        Cosmetic(id: "c.void", kind: .color, name: "Пустота", price: 250, color: SKColor(hex: 0x8A5CFF), emoji: nil, trail: nil),
        Cosmetic(id: "c.bubble", kind: .color, name: "Жвачка", price: 200, color: SKColor(hex: 0xFF7AC8), emoji: nil, trail: nil),
        Cosmetic(id: "c.ghost", kind: .color, name: "Призрак", price: 400, color: SKColor(hex: 0xF0F4FF), emoji: nil, trail: nil),
        Cosmetic(id: "c.rgb", kind: .color, name: "RGB-режим", price: 900, color: nil, emoji: nil, trail: nil)
    ]

    static let hats: [Cosmetic] = [
        Cosmetic(id: "h.none", kind: .hat, name: "Без всего", price: 0, color: nil, emoji: nil, trail: nil),
        Cosmetic(id: "h.shades", kind: .hat, name: "Очки-крутяк", price: 120, color: nil, emoji: "🕶", trail: nil),
        Cosmetic(id: "h.cap", kind: .hat, name: "Кепка", price: 120, color: nil, emoji: "🧢", trail: nil),
        Cosmetic(id: "h.phones", kind: .hat, name: "Наушники", price: 200, color: nil, emoji: "🎧", trail: nil),
        Cosmetic(id: "h.helmet", kind: .hat, name: "Каска", price: 220, color: nil, emoji: "⛑", trail: nil),
        Cosmetic(id: "h.tophat", kind: .hat, name: "Цилиндр", price: 300, color: nil, emoji: "🎩", trail: nil),
        Cosmetic(id: "h.alien", kind: .hat, name: "Пришелец", price: 400, color: nil, emoji: "👽", trail: nil),
        Cosmetic(id: "h.hero", kind: .hat, name: "Супергерой", price: 500, color: nil, emoji: "🦸", trail: nil),
        Cosmetic(id: "h.crown", kind: .hat, name: "Корона", price: 1000, color: nil, emoji: "👑", trail: nil)
    ]

    static let trails: [Cosmetic] = [
        Cosmetic(id: "t.sparks", kind: .trail, name: "Искры", price: 0, color: nil, emoji: "✨", trail: .sparks),
        Cosmetic(id: "t.fire", kind: .trail, name: "Огонь", price: 250, color: nil, emoji: "🔥", trail: .fire),
        Cosmetic(id: "t.bolt", kind: .trail, name: "Молнии", price: 300, color: nil, emoji: "⚡", trail: .lightning),
        Cosmetic(id: "t.stars", kind: .trail, name: "Звёзды", price: 200, color: nil, emoji: "⭐", trail: .stars),
        Cosmetic(id: "t.confetti", kind: .trail, name: "Конфетти", price: 250, color: nil, emoji: "🎉", trail: .confetti),
        Cosmetic(id: "t.hearts", kind: .trail, name: "Сердечки", price: 150, color: nil, emoji: "💖", trail: .hearts),
        Cosmetic(id: "t.bubbles", kind: .trail, name: "Пузыри", price: 150, color: nil, emoji: "💧", trail: .bubbles),
        Cosmetic(id: "t.rainbow", kind: .trail, name: "Радуга", price: 700, color: nil, emoji: "🌈", trail: .rainbow)
    ]

    static var all: [Cosmetic] { colors + hats + trails }

    static func find(_ id: String) -> Cosmetic? { all.first { $0.id == id } }

    static func items(of kind: CosmeticKind) -> [Cosmetic] {
        switch kind {
        case .color: return colors
        case .hat: return hats
        case .trail: return trails
        }
    }
}

// MARK: - Прокачка

enum UpgradeKind: String, CaseIterable {
    case damage, fireRate, hearts, magnet, dash, ult

    var title: String {
        switch self {
        case .damage: return "Мощь луча"
        case .fireRate: return "Скорострельность"
        case .hearts: return "Запас жизней"
        case .magnet: return "Магнит искр"
        case .dash: return "Перезарядка рывка"
        case .ult: return "Заряд супер-удара"
        }
    }

    var info: String {
        switch self {
        case .damage: return "+20% урона за уровень"
        case .fireRate: return "Стреляешь на 8% чаще"
        case .hearts: return "+1 сердце на старте"
        case .magnet: return "Искры летят издалека"
        case .dash: return "Рывок восстанавливается быстрее"
        case .ult: return "Супер-удар копится быстрее"
        }
    }

    var icon: String {
        switch self {
        case .damage: return "💥"
        case .fireRate: return "🔫"
        case .hearts: return "❤️"
        case .magnet: return "🧲"
        case .dash: return "💨"
        case .ult: return "🌟"
        }
    }

    var maxLevel: Int {
        switch self {
        case .hearts: return 3
        case .magnet, .dash, .ult: return 6
        default: return 10
        }
    }

    private var baseCost: Int {
        switch self {
        case .damage: return 80
        case .fireRate: return 90
        case .hearts: return 400
        case .magnet: return 60
        case .dash: return 120
        case .ult: return 140
        }
    }

    func cost(forLevel level: Int) -> Int {
        Int((Double(baseCost) * pow(1.5, Double(level))).rounded())
    }
}

// MARK: - Значки

struct Badge {
    let id: String
    let emoji: String
    let title: String
    let text: String
    let reward: Int
}

enum Badges {
    static let all: [Badge] = [
        Badge(id: "b.first", emoji: "🐣", title: "Первый вылет", text: "Сыграй один раз", reward: 30),
        Badge(id: "b.kills100", emoji: "🎯", title: "Охотник на Зевунов", text: "Победи 100 врагов", reward: 80),
        Badge(id: "b.kills1000", emoji: "☠️", title: "Гроза Скукотени", text: "Победи 1000 врагов", reward: 300),
        Badge(id: "b.boss", emoji: "🏆", title: "Босс повержен", text: "Победи первого босса", reward: 100),
        Badge(id: "b.boss10", emoji: "👑", title: "Охотник на боссов", text: "Победи 10 боссов", reward: 400),
        Badge(id: "b.combo20", emoji: "🔥", title: "В ударе", text: "Комбо ×20", reward: 80),
        Badge(id: "b.combo50", emoji: "🌋", title: "Неудержимый", text: "Комбо ×50", reward: 250),
        Badge(id: "b.score10k", emoji: "💯", title: "10 000 очков", text: "Набери 10 000 за забег", reward: 120),
        Badge(id: "b.score50k", emoji: "🚀", title: "50 000 очков", text: "Набери 50 000 за забег", reward: 400),
        Badge(id: "b.crew6", emoji: "🤝", title: "Своя банда", text: "Собери 6 союзников", reward: 150),
        Badge(id: "b.crew12", emoji: "🏰", title: "Вся команда", text: "Собери всех 12", reward: 500),
        Badge(id: "b.world6", emoji: "🌌", title: "До замка Графа", text: "Доберись до 6-го мира", reward: 250),
        Badge(id: "b.loop", emoji: "♾️", title: "Новая игра+", text: "Начни второй круг", reward: 500),
        Badge(id: "b.upgrades", emoji: "🔧", title: "Механик", text: "Купи 15 улучшений", reward: 150),
        Badge(id: "b.missions", emoji: "📋", title: "Исполнитель", text: "Выполни 10 заданий", reward: 200),
        Badge(id: "b.ult", emoji: "🌟", title: "Супер-удар!", text: "Используй супер-удар 20 раз", reward: 100),
        Badge(id: "b.style", emoji: "😎", title: "Стиляга", text: "Купи скин", reward: 30),
        Badge(id: "b.artist", emoji: "🎨", title: "Звездочёт", text: "Нарисуй 30 звёзд", reward: 60)
    ]

    static func check() -> [Badge] {
        let s = Save.shared
        var earned: [Badge] = []
        func test(_ id: String, _ condition: Bool) {
            guard condition, let badge = all.first(where: { $0.id == id }), s.award(badge) else { return }
            earned.append(badge)
        }
        test("b.first", s.runs >= 1)
        test("b.kills100", s.totalKills >= 100)
        test("b.kills1000", s.totalKills >= 1000)
        test("b.boss", s.bossesBeaten >= 1)
        test("b.boss10", s.bossesBeaten >= 10)
        test("b.combo20", s.bestCombo >= 20)
        test("b.combo50", s.bestCombo >= 50)
        test("b.score10k", s.bestScore >= 10_000)
        test("b.score50k", s.bestScore >= 50_000)
        test("b.crew6", s.rescuedFriends.count >= 6)
        test("b.crew12", s.rescuedFriends.count >= Friends.all.count)
        test("b.world6", s.bestWorldStep >= 5)
        test("b.loop", s.bestWorldStep >= 6)
        test("b.upgrades", s.totalUpgradeLevels >= 15)
        test("b.missions", s.missionsDone >= 10)
        test("b.ult", s.ultsUsed >= 20)
        test("b.style", !s.unlockedCosmetics.isEmpty)
        test("b.artist", s.canvasStars.count >= 30)
        return earned
    }
}

// MARK: - Бонусы

enum PowerKind: CaseIterable {
    case triple, laser, shield, magnet, slowmo, rocket

    var emoji: String {
        switch self {
        case .triple: return "🔱"
        case .laser: return "⚡"
        case .shield: return "🛡"
        case .magnet: return "🧲"
        case .slowmo: return "⏳"
        case .rocket: return "🚀"
        }
    }

    var title: String {
        switch self {
        case .triple: return "ТРОЙНОЙ ВЫСТРЕЛ"
        case .laser: return "ЛАЗЕР!"
        case .shield: return "ЩИТ"
        case .magnet: return "МАГНИТ"
        case .slowmo: return "ЗАМЕДЛЕНИЕ ВРЕМЕНИ"
        case .rocket: return "РАКЕТА!"
        }
    }

    var duration: TimeInterval {
        switch self {
        case .triple: return 9
        case .laser: return 5
        case .shield: return 0
        case .magnet: return 10
        case .slowmo: return 5
        case .rocket: return 4
        }
    }

    var color: SKColor {
        switch self {
        case .triple: return Palette.peach
        case .laser: return Palette.sky
        case .shield: return Palette.mint
        case .magnet: return Palette.berry
        case .slowmo: return Palette.lavender
        case .rocket: return Palette.sun
        }
    }
}

// MARK: - Неожиданные события

enum EventKind: CaseIterable {
    case meteorShower, sparkRain, ambush, laserGrid, goldenZevun, turbo, blackout, goldRush, broadcast

    var title: String {
        switch self {
        case .meteorShower: return "МЕТЕОРИТНЫЙ ДОЖДЬ!"
        case .sparkRain: return "ЛИВЕНЬ ИЗ ИСКР!"
        case .ambush: return "ЗАСАДА ЗЕВУНОВ!"
        case .laserGrid: return "ЛАЗЕРНАЯ СЕТКА!"
        case .goldenZevun: return "ЗОЛОТОЙ ЗЕВУН! ЛОВИ!"
        case .turbo: return "ТУРБО-РЕЖИМ ×2"
        case .blackout: return "ГРАФ ВЫКЛЮЧИЛ СВЕТ!"
        case .goldRush: return "ЗОЛОТАЯ ЛИХОРАДКА!"
        case .broadcast: return "ГРАФ ВЫХОДИТ НА СВЯЗЬ…"
        }
    }

    var emoji: String {
        switch self {
        case .meteorShower: return "☄️"
        case .sparkRain: return "✨"
        case .ambush: return "😤"
        case .laserGrid: return "🚨"
        case .goldenZevun: return "🤑"
        case .turbo: return "⚡"
        case .blackout: return "🌑"
        case .goldRush: return "💰"
        case .broadcast: return "📺"
        }
    }

    var duration: TimeInterval {
        switch self {
        case .meteorShower: return 6
        case .sparkRain: return 5
        case .ambush: return 2
        case .laserGrid: return 7
        case .goldenZevun: return 1
        case .turbo: return 6
        case .blackout: return 7
        case .goldRush: return 6
        case .broadcast: return 1
        }
    }
}

// MARK: - Ежедневные задания

enum MissionKind: String, Codable, CaseIterable {
    case kills, sparks, distance, boss, dashes, nearMisses, ults, combo, score
}

struct Mission: Codable {
    let kind: MissionKind
    let target: Int
    var progress: Int
    var done: Bool

    var reward: Int {
        switch kind {
        case .boss: return 150
        case .combo, .score: return 120
        default: return 80
        }
    }

    var text: String {
        switch kind {
        case .kills: return "Победи \(target) врагов"
        case .sparks: return "Собери \(target) искр"
        case .distance: return "Пролети \(target) м за забег"
        case .boss: return "Победи босса"
        case .dashes: return "Сделай \(target) рывков"
        case .nearMisses: return "\(target) раз пролети впритык"
        case .ults: return "Используй супер-удар \(target) раз"
        case .combo: return "Сделай комбо ×\(target)"
        case .score: return "Набери \(target) очков за забег"
        }
    }

    var icon: String {
        switch kind {
        case .kills: return "🎯"
        case .sparks: return "✨"
        case .distance: return "📏"
        case .boss: return "👹"
        case .dashes: return "💨"
        case .nearMisses: return "😱"
        case .ults: return "🌟"
        case .combo: return "🔥"
        case .score: return "💯"
        }
    }
}

struct MissionBoard: Codable {
    let day: String
    var list: [Mission]

    static func generate(day: String) -> MissionBoard {
        var rng = SeededRandom(seed: day.unicodeScalars.reduce(UInt64(7)) { $0 &* 31 &+ UInt64($1.value) })
        let kinds = MissionKind.allCases.shuffled(using: &rng).prefix(3)
        let list = kinds.map { kind -> Mission in
            let target: Int
            switch kind {
            case .kills: target = [40, 60, 80].randomElement(using: &rng) ?? 50
            case .sparks: target = [150, 250, 400].randomElement(using: &rng) ?? 200
            case .distance: target = [800, 1200, 1800].randomElement(using: &rng) ?? 1000
            case .boss: target = 1
            case .dashes: target = [10, 20, 30].randomElement(using: &rng) ?? 15
            case .nearMisses: target = [10, 20, 30].randomElement(using: &rng) ?? 15
            case .ults: target = [2, 3, 5].randomElement(using: &rng) ?? 3
            case .combo: target = [15, 25, 35].randomElement(using: &rng) ?? 20
            case .score: target = [5000, 10000, 20000].randomElement(using: &rng) ?? 8000
            }
            return Mission(kind: kind, target: target, progress: 0, done: false)
        }
        return MissionBoard(day: day, list: Array(list))
    }

    /// Применяет результат забега. Возвращает только что выполненные задания.
    mutating func apply(_ r: Save.RunResult) -> [Mission] {
        var completed: [Mission] = []
        for i in list.indices where !list[i].done {
            var m = list[i]
            switch m.kind {
            case .kills: m.progress += r.kills
            case .sparks: m.progress += r.sparks
            case .distance: m.progress = max(m.progress, r.distance)
            case .boss: m.progress += r.bosses
            case .dashes: m.progress += r.dashes
            case .nearMisses: m.progress += r.nearMisses
            case .ults: m.progress += r.ults
            case .combo: m.progress = max(m.progress, r.bestCombo)
            case .score: m.progress = max(m.progress, r.score)
            }
            if m.progress >= m.target {
                m.done = true
                completed.append(m)
            }
            list[i] = m
        }
        return completed
    }
}
