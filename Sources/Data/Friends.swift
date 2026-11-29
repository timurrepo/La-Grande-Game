//
//  Friends.swift
//  Команда Люми: 12 союзников, которых Граф Скукотень запер в пузырях-ловушках.
//  Спасённого союзника можно взять в забег — у каждого своя суперспособность.
//

import SpriteKit

enum Perk {
    case sparkBonus, critChance, dashMaster, extraHeart, rapidFire, startShield
    case heavyShots, ultCharger, revive, longPowers, magnet, bossHunter

    var text: String {
        switch self {
        case .sparkBonus: return "+25% искр за забег"
        case .critChance: return "20% шанс крит-урона ×3"
        case .dashMaster: return "Рывок перезаряжается вдвое быстрее"
        case .extraHeart: return "+1 сердце на старте"
        case .rapidFire: return "Стрельба на 20% быстрее"
        case .startShield: return "Старт с щитом"
        case .heavyShots: return "Выстрелы пробивают врагов насквозь"
        case .ultCharger: return "Супер-удар копится в 1.5 раза быстрее"
        case .revive: return "Один раз воскрешает бесплатно"
        case .longPowers: return "Бонусы действуют на 50% дольше"
        case .magnet: return "Мощный магнит для искр"
        case .bossHunter: return "+50% урона по боссам"
        }
    }
}

struct Friend: Equatable {
    let id: String
    let name: String
    let emoji: String
    let worldIndex: Int
    let perk: Perk
    let story: String
    let thanks: String

    static func == (a: Friend, b: Friend) -> Bool { a.id == b.id }
}

enum Friends {
    static let all: [Friend] = [
        Friend(id: "raccoon", name: "Енот Байт", emoji: "🦝", worldIndex: 0, perk: .sparkBonus,
               story: "Хакер-самоучка. Взломал копилку Графа и попался. Говорит, что это была «проверка безопасности».",
               thanks: "Свобода! Пароль от копилки Графа — «1234». Серьёзно."),
        Friend(id: "owl", name: "Сова Сканер", emoji: "🦉", worldIndex: 0, perk: .critChance,
               story: "Видит слабые места любого врага. И любой домашки. Особенно домашки.",
               thanks: "Вижу у Зевунов слабое место. Это всё их тело."),
        Friend(id: "fox", name: "Лис Финт", emoji: "🦊", worldIndex: 1, perk: .dashMaster,
               story: "Самый быстрый лис Страны Снов. Однажды обогнал собственную тень, и та обиделась.",
               thanks: "Наконец-то! Я тут чуть не уснул от скуки. Буквально."),
        Friend(id: "bear", name: "Медведь Танк", emoji: "🐻", worldIndex: 1, perk: .extraHeart,
               story: "Большой, мягкий и непробиваемый. Любит мёд и громкие взрывы.",
               thanks: "РРР! В смысле — спасибо. Я теперь твой щит."),
        Friend(id: "cat", name: "Кот Мяутник", emoji: "🐱", worldIndex: 2, perk: .rapidFire,
               story: "Космонавт в отставке. Летал на Луну, но вернулся — там нет коробок.",
               thanks: "Мяу-ракеты к бою! Стреляем быстрее!"),
        Friend(id: "frog", name: "Лягух Прыг", emoji: "🐸", worldIndex: 2, perk: .startShield,
               story: "Изобрёл пузырь-щит, но сам в нём и застрял. Ирония.",
               thanks: "Ква! Теперь мой пузырь будет защищать ТЕБЯ."),
        Friend(id: "panda", name: "Панда Кунг-Фу", emoji: "🐼", worldIndex: 3, perk: .heavyShots,
               story: "Мастер боевых искусств. Чёрный пояс. И белый. Она вся такая.",
               thanks: "Мои удары пробивают насквозь. Твои теперь тоже."),
        Friend(id: "penguin", name: "Пингвин Турбо", emoji: "🐧", worldIndex: 3, perk: .ultCharger,
               story: "Не умеет летать, но очень этого хочет. Поэтому собрал реактивный ранец.",
               thanks: "Турбо-заряд активирован! Супер-удар будет чаще!"),
        Friend(id: "turtle", name: "Черепаха Броня", emoji: "🐢", worldIndex: 4, perk: .revive,
               story: "Ей 300 лет, и она видела всё. Даже как Граф Скукотень был весёлым.",
               thanks: "Я помогу тебе встать, если упадёшь. Один раз. Я же не волшебница… хотя…"),
        Friend(id: "unicorn", name: "Единорог Глиттер", emoji: "🦄", worldIndex: 4, perk: .longPowers,
               story: "Блестит так, что Зевуны жмурятся. Это её главное оружие.",
               thanks: "Блёстки — это не просто красиво. Это СИЛА."),
        Friend(id: "dog", name: "Пёс Нюх", emoji: "🐶", worldIndex: 5, perk: .magnet,
               story: "Чует искры за километр. Однажды нашёл клад. Это была косточка, но всё равно.",
               thanks: "Гав! Я чую искры! ВЕЗДЕ!"),
        Friend(id: "koala", name: "Коала Соня", emoji: "🐨", worldIndex: 5, perk: .bossHunter,
               story: "Когда-то была лучшей подругой Графа Скукотеня. Она знает его секрет.",
               thanks: "Я знаю, где у боссов кнопка «выкл». Ну, почти.")
    ]

    static func find(_ id: String) -> Friend? { all.first { $0.id == id } }

    static func friends(inWorld index: Int) -> [Friend] {
        all.filter { $0.worldIndex == index % Worlds.all.count }
    }
}
