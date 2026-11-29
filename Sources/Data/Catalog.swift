//
//  Catalog.swift
//  Наряды для Люми, значки-достижения, волшебные подарки и неожиданные события.
//

import SpriteKit

// MARK: - Наряды

enum CosmeticKind {
    case color, hat, trail
}

enum TrailStyle {
    case sparks, hearts, stars, bubbles, rainbow, confetti
}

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
        Cosmetic(id: "c.sun", kind: .color, name: "Солнышко", price: 0, color: SKColor(hex: 0xFFD54A), emoji: nil, trail: nil),
        Cosmetic(id: "c.mint", kind: .color, name: "Мятный", price: 60, color: SKColor(hex: 0x6EF0C0), emoji: nil, trail: nil),
        Cosmetic(id: "c.pink", kind: .color, name: "Розовый", price: 60, color: SKColor(hex: 0xFF8FC7), emoji: nil, trail: nil),
        Cosmetic(id: "c.sky", kind: .color, name: "Небесный", price: 80, color: SKColor(hex: 0x7CC8FF), emoji: nil, trail: nil),
        Cosmetic(id: "c.lilac", kind: .color, name: "Сиреневый", price: 80, color: SKColor(hex: 0xC2A8FF), emoji: nil, trail: nil),
        Cosmetic(id: "c.peach", kind: .color, name: "Персик", price: 100, color: SKColor(hex: 0xFFAA7A), emoji: nil, trail: nil),
        Cosmetic(id: "c.moon", kind: .color, name: "Лунный", price: 150, color: SKColor(hex: 0xF2F4FF), emoji: nil, trail: nil),
        Cosmetic(id: "c.rainbow", kind: .color, name: "Радужный", price: 400, color: nil, emoji: nil, trail: nil)
    ]

    static let hats: [Cosmetic] = [
        Cosmetic(id: "h.none", kind: .hat, name: "Без шапки", price: 0, color: nil, emoji: nil, trail: nil),
        Cosmetic(id: "h.bow", kind: .hat, name: "Бантик", price: 50, color: nil, emoji: "🎀", trail: nil),
        Cosmetic(id: "h.flower", kind: .hat, name: "Цветочек", price: 50, color: nil, emoji: "🌸", trail: nil),
        Cosmetic(id: "h.berry", kind: .hat, name: "Ягодка", price: 70, color: nil, emoji: "🍓", trail: nil),
        Cosmetic(id: "h.cap", kind: .hat, name: "Кепка", price: 90, color: nil, emoji: "🧢", trail: nil),
        Cosmetic(id: "h.star", kind: .hat, name: "Звёздочка", price: 120, color: nil, emoji: "⭐", trail: nil),
        Cosmetic(id: "h.tophat", kind: .hat, name: "Цилиндр", price: 160, color: nil, emoji: "🎩", trail: nil),
        Cosmetic(id: "h.grad", kind: .hat, name: "Умник", price: 200, color: nil, emoji: "🎓", trail: nil),
        Cosmetic(id: "h.crown", kind: .hat, name: "Корона", price: 350, color: nil, emoji: "👑", trail: nil)
    ]

    static let trails: [Cosmetic] = [
        Cosmetic(id: "t.sparks", kind: .trail, name: "Искорки", price: 0, color: nil, emoji: "✨", trail: .sparks),
        Cosmetic(id: "t.hearts", kind: .trail, name: "Сердечки", price: 120, color: nil, emoji: "💖", trail: .hearts),
        Cosmetic(id: "t.stars", kind: .trail, name: "Звёздочки", price: 120, color: nil, emoji: "⭐", trail: .stars),
        Cosmetic(id: "t.bubbles", kind: .trail, name: "Пузырьки", price: 150, color: nil, emoji: "💧", trail: .bubbles),
        Cosmetic(id: "t.confetti", kind: .trail, name: "Конфетти", price: 200, color: nil, emoji: "🎉", trail: .confetti),
        Cosmetic(id: "t.rainbow", kind: .trail, name: "Радуга", price: 300, color: nil, emoji: "🌈", trail: .rainbow)
    ]

    static var all: [Cosmetic] { colors + hats + trails }

    static func find(_ id: String) -> Cosmetic? {
        all.first { $0.id == id }
    }

    static func items(of kind: CosmeticKind) -> [Cosmetic] {
        switch kind {
        case .color: return colors
        case .hat: return hats
        case .trail: return trails
        }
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
        Badge(id: "b.first", emoji: "🐣", title: "Первый полёт", text: "Полетай один раз", reward: 20),
        Badge(id: "b.500", emoji: "🎈", title: "Далеко-далеко", text: "Пролети 500 метров", reward: 30),
        Badge(id: "b.2000", emoji: "🚀", title: "Путешественник", text: "Пролети 2000 метров за полёт", reward: 80),
        Badge(id: "b.friend", emoji: "🤝", title: "Новый друг", text: "Спаси первого зверёнка", reward: 30),
        Badge(id: "b.friends6", emoji: "🎪", title: "Весёлая компания", text: "Спаси 6 зверят", reward: 80),
        Badge(id: "b.friends12", emoji: "🏰", title: "Все дома!", text: "Спаси всех 12 зверят", reward: 300),
        Badge(id: "b.drema", emoji: "😂", title: "Смешинка", text: "Рассмеши Серую Дрёму", reward: 50),
        Badge(id: "b.drema10", emoji: "💖", title: "Лучшие друзья", text: "Рассмеши Дрёму 10 раз", reward: 150),
        Badge(id: "b.lights1000", emoji: "💡", title: "Светоч", text: "Собери 1000 огоньков всего", reward: 100),
        Badge(id: "b.world6", emoji: "🌌", title: "До звёзд", text: "Долети до Звёздного Океана", reward: 150),
        Badge(id: "b.dream2", emoji: "♾️", title: "Второй сон", text: "Начни второй сон", reward: 250),
        Badge(id: "b.style", emoji: "🎀", title: "Модник", text: "Купи наряд в Мастерской", reward: 20),
        Badge(id: "b.artist", emoji: "🎨", title: "Звездочёт", text: "Нарисуй 15 звёзд на небе", reward: 40),
        Badge(id: "b.events", emoji: "🎢", title: "Сюрпризы!", text: "Увидь 10 неожиданных событий", reward: 60),
        Badge(id: "b.reader", emoji: "📖", title: "Книжный червячок", text: "Прочитай 4 главы сказки", reward: 40)
    ]

    /// Проверяет, какие значки только что заработаны.
    static func check(lastRunDistance: Int) -> [Badge] {
        let s = Save.shared
        var earned: [Badge] = []
        func test(_ id: String, _ condition: Bool) {
            guard condition, let badge = all.first(where: { $0.id == id }), s.award(badge) else { return }
            earned.append(badge)
        }
        test("b.first", s.runs >= 1)
        test("b.500", s.bestDistance >= 500)
        test("b.2000", lastRunDistance >= 2000)
        test("b.friend", s.rescuedFriends.count >= 1)
        test("b.friends6", s.rescuedFriends.count >= 6)
        test("b.friends12", s.rescuedFriends.count >= Friends.all.count)
        test("b.drema", s.dremasBefriended >= 1)
        test("b.drema10", s.dremasBefriended >= 10)
        test("b.lights1000", s.totalLights >= 1000)
        test("b.world6", s.bestWorldStep >= 5)
        test("b.dream2", s.bestWorldStep >= 6)
        test("b.style", s.unlockedCosmetics.count >= 1)
        test("b.artist", s.canvasStars.count >= 15)
        test("b.events", s.eventsSeen >= 10)
        test("b.reader", s.chaptersUnlocked >= 4)
        return earned
    }
}

// MARK: - Волшебные подарки

enum PowerKind: CaseIterable {
    case magnet, shield, rocket, double, rainbow

    var emoji: String {
        switch self {
        case .magnet: return "🧲"
        case .shield: return "🛡"
        case .rocket: return "🚀"
        case .double: return "✨"
        case .rainbow: return "🌈"
        }
    }

    var title: String {
        switch self {
        case .magnet: return "Магнитик!"
        case .shield: return "Пузырь-щит!"
        case .rocket: return "Ракета!"
        case .double: return "Двойные огоньки!"
        case .rainbow: return "Радуга-неуязвимость!"
        }
    }

    var duration: TimeInterval {
        switch self {
        case .magnet: return 9
        case .shield: return 0
        case .rocket: return 3.5
        case .double: return 10
        case .rainbow: return 6
        }
    }

    var color: SKColor {
        switch self {
        case .magnet: return Palette.berry
        case .shield: return Palette.sky
        case .rocket: return Palette.peach
        case .double: return Palette.sun
        case .rainbow: return Palette.lavender
        }
    }
}

// MARK: - Неожиданные события (повороты)

enum EventKind: CaseIterable {
    case windGust, starfall, rainbowBridge, whale, nightfall, giftBox, friendParade, sleepyRain, bigOrb

    var title: String {
        switch self {
        case .windGust: return "Ух! Ветер-шалун!"
        case .starfall: return "Звездопад!"
        case .rainbowBridge: return "Радужный мост!"
        case .whale: return "Плывёт кит Облакон!"
        case .nightfall: return "Ой, стемнело! Свети ярче!"
        case .giftBox: return "Подарок с неба!"
        case .friendParade: return "Парад зверят!"
        case .sleepyRain: return "Сонный дождик! Осторожно!"
        case .bigOrb: return "Огромный огонёк!"
        }
    }

    var emoji: String {
        switch self {
        case .windGust: return "🌬"
        case .starfall: return "🌠"
        case .rainbowBridge: return "🌈"
        case .whale: return "🐋"
        case .nightfall: return "🌑"
        case .giftBox: return "🎁"
        case .friendParade: return "🎉"
        case .sleepyRain: return "🌧"
        case .bigOrb: return "🌟"
        }
    }

    var duration: TimeInterval {
        switch self {
        case .windGust: return 5
        case .starfall: return 5
        case .rainbowBridge: return 3
        case .whale: return 7
        case .nightfall: return 7
        case .giftBox: return 1
        case .friendParade: return 5
        case .sleepyRain: return 5
        case .bigOrb: return 1
        }
    }
}
