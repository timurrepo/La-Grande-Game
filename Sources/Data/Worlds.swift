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
              name: "Облачный Лес",
              emoji: "☁️",
              skyTopDay: SKColor(hex: 0x8ED8FF), skyBottomDay: SKColor(hex: 0xE8FAFF),
              skyTopNight: SKColor(hex: 0x1C2A6B), skyBottomNight: SKColor(hex: 0x4E5BB8),
              accentDay: SKColor(hex: 0x3CB4E8), accentNight: SKColor(hex: 0x8FD3FF),
              decor: .clouds,
              decorEmojis: ["☁️", "🌤", "🎈", "🌳"],
              particleColorDay: SKColor(hex: 0xFFFFFF), particleColorNight: SKColor(hex: 0xCFE8FF),
              hazardName: "Дрёмки-тучки",
              tagline: "Здесь деревья растут прямо на облаках"),
        World(index: 1,
              name: "Конфетные Острова",
              emoji: "🍭",
              skyTopDay: SKColor(hex: 0xFFB3D9), skyBottomDay: SKColor(hex: 0xFFF0E0),
              skyTopNight: SKColor(hex: 0x4A1D5C), skyBottomNight: SKColor(hex: 0x9C3D7E),
              accentDay: SKColor(hex: 0xF0569A), accentNight: SKColor(hex: 0xFF9BCB),
              decor: .candy,
              decorEmojis: ["🍭", "🍬", "🍩", "🧁", "🍪"],
              particleColorDay: SKColor(hex: 0xFF7BB5), particleColorNight: SKColor(hex: 0xFFC2E0),
              hazardName: "Липкие тучки",
              tagline: "Тут всё сладкое — даже дождик"),
        World(index: 2,
              name: "Подводное Царство",
              emoji: "🐠",
              skyTopDay: SKColor(hex: 0x5CD6E0), skyBottomDay: SKColor(hex: 0xD9FFF5),
              skyTopNight: SKColor(hex: 0x062E4A), skyBottomNight: SKColor(hex: 0x116A7A),
              accentDay: SKColor(hex: 0x1EA8B8), accentNight: SKColor(hex: 0x6FF0E6),
              decor: .sea,
              decorEmojis: ["🐠", "🐟", "🐚", "🐙", "🦀"],
              particleColorDay: SKColor(hex: 0xFFFFFF), particleColorNight: SKColor(hex: 0x9FF7FF),
              hazardName: "Сонные медузки",
              tagline: "Люми светит даже под водой"),
        World(index: 3,
              name: "Осенняя Чаща",
              emoji: "🍂",
              skyTopDay: SKColor(hex: 0xFFC27A), skyBottomDay: SKColor(hex: 0xFFF2D6),
              skyTopNight: SKColor(hex: 0x3D2012), skyBottomNight: SKColor(hex: 0x8A4A22),
              accentDay: SKColor(hex: 0xE5762E), accentNight: SKColor(hex: 0xFFB070),
              decor: .forest,
              decorEmojis: ["🍂", "🍁", "🍄", "🌲", "🌰"],
              particleColorDay: SKColor(hex: 0xF08A3C), particleColorNight: SKColor(hex: 0xFFC27A),
              hazardName: "Ворчливые листопады",
              tagline: "Листья шуршат сказки"),
        World(index: 4,
              name: "Ледяные Горы",
              emoji: "❄️",
              skyTopDay: SKColor(hex: 0xA8E4FF), skyBottomDay: SKColor(hex: 0xF5FCFF),
              skyTopNight: SKColor(hex: 0x14233D), skyBottomNight: SKColor(hex: 0x3D6A8F),
              accentDay: SKColor(hex: 0x5AB0E6), accentNight: SKColor(hex: 0xBDEBFF),
              decor: .ice,
              decorEmojis: ["❄️", "⛄", "🏔", "🌨"],
              particleColorDay: SKColor(hex: 0xFFFFFF), particleColorNight: SKColor(hex: 0xE6F7FF),
              hazardName: "Морозные тучки",
              tagline: "Снежинки здесь умеют петь"),
        World(index: 5,
              name: "Звёздный Океан",
              emoji: "🌌",
              skyTopDay: SKColor(hex: 0xB9A2FF), skyBottomDay: SKColor(hex: 0xFFE8F5),
              skyTopNight: SKColor(hex: 0x0B0820), skyBottomNight: SKColor(hex: 0x3A1F6B),
              accentDay: SKColor(hex: 0x8A63E8), accentNight: SKColor(hex: 0xD2B8FF),
              decor: .space,
              decorEmojis: ["⭐", "🌙", "☄️", "🌍", "✨"],
              particleColorDay: SKColor(hex: 0xFFF0A0), particleColorNight: SKColor(hex: 0xFFFFFF),
              hazardName: "Тёмные кометки",
              tagline: "Где-то здесь спит Великий Фонарь")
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
        CGFloat(650 + min(step, 12) * 60)
    }
}
