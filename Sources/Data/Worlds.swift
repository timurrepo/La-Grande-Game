//
//  Worlds.swift
//  Шесть волшебных миров Страны Снов. После шестого всё начинается заново — но сон становится глубже.
//

import SpriteKit

enum DecorStyle {
    case clouds, candy, sea, forest, ice, space
}

struct World {
    let index: Int
    let name: String
    let emoji: String
    let skyTopDay: SKColor
    let skyBottomDay: SKColor
    let skyTopNight: SKColor
    let skyBottomNight: SKColor
    let accentDay: SKColor
    let accentNight: SKColor
    let decor: DecorStyle
    let decorEmojis: [String]
    let particleColorDay: SKColor
    let particleColorNight: SKColor
    let hazardName: String
    let tagline: String

    var skyTop: SKColor { Theme.isDark ? skyTopNight : skyTopDay }
    var skyBottom: SKColor { Theme.isDark ? skyBottomNight : skyBottomDay }
    var accent: SKColor { Theme.isDark ? accentNight : accentDay }
    var particleColor: SKColor { Theme.isDark ? particleColorNight : particleColorDay }
}

enum Worlds {
    static let all: [World] = [
        World(index: 0,
              name: "Облачный Хайвей",
              emoji: "☁️",
              skyTopDay: SKColor(hex: 0x8ED8FF), skyBottomDay: SKColor(hex: 0xE8FAFF),
              skyTopNight: SKColor(hex: 0x1C2A6B), skyBottomNight: SKColor(hex: 0x4E5BB8),
              accentDay: SKColor(hex: 0x3CB4E8), accentNight: SKColor(hex: 0x8FD3FF),
              decor: .clouds,
              decorEmojis: ["☁️", "🌤", "🎈", "🛸"],
              particleColorDay: SKColor(hex: 0xFFFFFF), particleColorNight: SKColor(hex: 0xCFE8FF),
              hazardName: "Зевуны",
              tagline: "Самая быстрая трасса Страны Снов"),
        World(index: 1,
              name: "Конфетный Квартал",
              emoji: "🍭",
              skyTopDay: SKColor(hex: 0xFFB3D9), skyBottomDay: SKColor(hex: 0xFFF0E0),
              skyTopNight: SKColor(hex: 0x4A1D5C), skyBottomNight: SKColor(hex: 0x9C3D7E),
              accentDay: SKColor(hex: 0xF0569A), accentNight: SKColor(hex: 0xFF9BCB),
              decor: .candy,
              decorEmojis: ["🍭", "🍬", "🍩", "🧁", "🍪"],
              particleColorDay: SKColor(hex: 0xFF7BB5), particleColorNight: SKColor(hex: 0xFFC2E0),
              hazardName: "Липкие тучки",
              tagline: "Осторожно: здесь кусаются даже пончики"),
        World(index: 2,
              name: "Неоновая Бездна",
              emoji: "🐠",
              skyTopDay: SKColor(hex: 0x5CD6E0), skyBottomDay: SKColor(hex: 0xD9FFF5),
              skyTopNight: SKColor(hex: 0x062E4A), skyBottomNight: SKColor(hex: 0x116A7A),
              accentDay: SKColor(hex: 0x1EA8B8), accentNight: SKColor(hex: 0x6FF0E6),
              decor: .sea,
              decorEmojis: ["🐠", "🦑", "🐚", "🐙", "🦈"],
              particleColorDay: SKColor(hex: 0xFFFFFF), particleColorNight: SKColor(hex: 0x9FF7FF),
              hazardName: "Сонные медузки",
              tagline: "Глубоко, темно и очень странно"),
        World(index: 3,
              name: "Грибной Лабиринт",
              emoji: "🍂",
              skyTopDay: SKColor(hex: 0xFFC27A), skyBottomDay: SKColor(hex: 0xFFF2D6),
              skyTopNight: SKColor(hex: 0x3D2012), skyBottomNight: SKColor(hex: 0x8A4A22),
              accentDay: SKColor(hex: 0xE5762E), accentNight: SKColor(hex: 0xFFB070),
              decor: .forest,
              decorEmojis: ["🍄", "🌲", "🍁", "🕸", "🌰"],
              particleColorDay: SKColor(hex: 0xF08A3C), particleColorNight: SKColor(hex: 0xFFC27A),
              hazardName: "Ворчливые листопады",
              tagline: "Не смотри грибам в глаза"),
        World(index: 4,
              name: "Ледяная Цитадель",
              emoji: "❄️",
              skyTopDay: SKColor(hex: 0xA8E4FF), skyBottomDay: SKColor(hex: 0xF5FCFF),
              skyTopNight: SKColor(hex: 0x14233D), skyBottomNight: SKColor(hex: 0x3D6A8F),
              accentDay: SKColor(hex: 0x5AB0E6), accentNight: SKColor(hex: 0xBDEBFF),
              decor: .ice,
              decorEmojis: ["❄️", "🏔", "🧊", "🌨"],
              particleColorDay: SKColor(hex: 0xFFFFFF), particleColorNight: SKColor(hex: 0xE6F7FF),
              hazardName: "Морозные тучки",
              tagline: "Холодно. Скользко. Опасно."),
        World(index: 5,
              name: "Замок Скукотеня",
              emoji: "🌌",
              skyTopDay: SKColor(hex: 0xB9A2FF), skyBottomDay: SKColor(hex: 0xFFE8F5),
              skyTopNight: SKColor(hex: 0x0B0820), skyBottomNight: SKColor(hex: 0x3A1F6B),
              accentDay: SKColor(hex: 0x8A63E8), accentNight: SKColor(hex: 0xD2B8FF),
              decor: .space,
              decorEmojis: ["🏰", "🌙", "🦇", "⭐", "🕯"],
              particleColorDay: SKColor(hex: 0xFFF0A0), particleColorNight: SKColor(hex: 0xFFFFFF),
              hazardName: "Тёмные кометки",
              tagline: "Логово самого скучного злодея")
    ]

    static func world(forStep step: Int) -> World {
        all[((step % all.count) + all.count) % all.count]
    }

    /// Какой это «сон» по счёту (каждые 6 миров — новый, более глубокий сон).
    static func dreamNumber(forStep step: Int) -> Int {
        step / all.count + 1
    }

    /// Длина мира в метрах (растёт понемногу, но не становится слишком долгой для ребёнка).
    static func length(forStep step: Int) -> CGFloat {
        CGFloat(900 + min(step, 12) * 80)
    }
}

// MARK: - Боссы

struct BossInfo {
    let name: String
    let emoji: String
    let color: SKColor
    let taunt: String
    let defeat: String
    let patterns: [Int]
}

enum Bosses {
    static let list: [BossInfo] = [
        BossInfo(name: "Тик-Так Террор", emoji: "⏰", color: SKColor(hex: 0xFF6B6B),
                 taunt: "ДЗЫНЬ! Подъём! Пора в школу! Навсегда!",
                 defeat: "Ну и ладно… поставлю себя на воскресенье…",
                 patterns: [0, 1, 4]),
        BossInfo(name: "Пончик-Громила", emoji: "🍩", color: SKColor(hex: 0xFF8FC7),
                 taunt: "Я сладкий снаружи и злой внутри!",
                 defeat: "Меня… съели… морально…",
                 patterns: [0, 2, 5]),
        BossInfo(name: "Кракен Зевака", emoji: "🐙", color: SKColor(hex: 0x6FF0E6),
                 taunt: "У меня восемь щупалец и все хотят спать. Ты тоже захочешь!",
                 defeat: "Буль-буль… ладно, ты крутой.",
                 patterns: [1, 3, 5]),
        BossInfo(name: "Гриб-Гипнотизёр", emoji: "🍄", color: SKColor(hex: 0xFFB070),
                 taunt: "Смотри мне в глаза… тебе скучно… тебе ОЧЕНЬ скучно…",
                 defeat: "Не работает гипноз на весёлых! Нечестно!",
                 patterns: [2, 3, 4]),
        BossInfo(name: "Снеговик-Мегатрон", emoji: "⛄", color: SKColor(hex: 0xBDEBFF),
                 taunt: "ЗАМОРОЗИТЬ ВЕСЕЛЬЕ. ЗАПУСК ПРОТОКОЛА «ЗИМА».",
                 defeat: "ОШИБКА 404: ВЕСЕЛЬЕ НЕ НАЙДЕНО… ой, найдено.",
                 patterns: [0, 3, 5]),
        BossInfo(name: "Граф Скукотень", emoji: "🎩", color: SKColor(hex: 0xB9A2FF),
                 taunt: "Я сделаю этот мир СЕРЫМ, СКУЧНЫМ и БЕЗ ВАЙФАЯ!",
                 defeat: "Ты… победил меня… это было… ВЕСЕЛО?!",
                 patterns: [1, 2, 4, 5])
    ]

    static func info(forStep step: Int) -> BossInfo {
        list[((step % list.count) + list.count) % list.count]
    }
}
