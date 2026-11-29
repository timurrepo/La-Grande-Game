//
//  Friends.swift
//  Двенадцать потерявшихся зверят. Каждого можно спасти, а потом взять с собой в полёт.
//

import SpriteKit

enum Perk {
    case magnet        // огоньки притягиваются издалека
    case luckyFinder   // иногда огонёк считается за два
    case startShield   // полёт начинается с пузырём-щитом
    case slowDrain     // свет тратится медленнее
    case softHits      // тучки отнимают меньше света
    case morePowers    // волшебные подарки встречаются чаще
    case longPowers    // подарки действуют дольше
    case starKeys      // ключики появляются быстрее
    case bigStart      // полёт начинается с полным светом и ракетой
    case friendFinder  // зверята в пузырях встречаются чаще
    case nightVision   // в темноте вокруг Люми светлее
    case secondWind    // будит Люми дважды за полёт

    var text: String {
        switch self {
        case .magnet: return "Огоньки сами летят к Люми"
        case .luckyFinder: return "Иногда огонёк считается за два"
        case .startShield: return "Полёт начинается с пузырём-щитом"
        case .slowDrain: return "Свет Люми тратится медленнее"
        case .softHits: return "Тучки почти не забирают свет"
        case .morePowers: return "Волшебные подарки — чаще"
        case .longPowers: return "Подарки работают дольше"
        case .starKeys: return "Звёздные ключики — чаще"
        case .bigStart: return "Старт с ракетой!"
        case .friendFinder: return "Чаще встречаются зверята"
        case .nightVision: return "В темноте светлее"
        case .secondWind: return "Будит Люми дважды за полёт"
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
        Friend(id: "bunny", name: "Зайка Пип", emoji: "🐰", worldIndex: 0, perk: .magnet,
               story: "Пип прыгал по облакам так высоко, что запутался в тумане.",
               thanks: "Ура! Я снова вижу небо!"),
        Friend(id: "owl", name: "Совёнок Ух", emoji: "🦉", worldIndex: 0, perk: .nightVision,
               story: "Ух знает все звёзды по именам, но Дрёма спрятала их от него.",
               thanks: "Ух-ух! Теперь я помогу тебе в темноте!"),
        Friend(id: "cat", name: "Котёнок Мур", emoji: "🐱", worldIndex: 1, perk: .luckyFinder,
               story: "Мур нашёл леденец размером с дом и уснул прямо на нём.",
               thanks: "Мур-р-р! Я знаю, где спрятаны огоньки!"),
        Friend(id: "unicorn", name: "Единорожка Искра", emoji: "🦄", worldIndex: 1, perk: .longPowers,
               story: "Искра раскрашивала радугу, но краски стали серыми.",
               thanks: "Мои краски вернулись! Держи немножко волшебства!"),
        Friend(id: "turtle", name: "Черепашка Тихоня", emoji: "🐢", worldIndex: 2, perk: .slowDrain,
               story: "Тихоня никуда не спешит. Даже когда очень надо.",
               thanks: "Спасибо… Давай полетим… не спеша…"),
        Friend(id: "frog", name: "Лягушонок Квак", emoji: "🐸", worldIndex: 2, perk: .softHits,
               story: "Квак мечтает стать принцем, но пока стал пузырём.",
               thanks: "Ква! Тучки мне не страшны!"),
        Friend(id: "fox", name: "Лисёнок Рыжик", emoji: "🦊", worldIndex: 3, perk: .morePowers,
               story: "Рыжик собирал жёлуди и не заметил, как наступила Дрёма.",
               thanks: "Я знаю, где растут волшебные подарки!"),
        Friend(id: "bear", name: "Медвежонок Бу", emoji: "🐻", worldIndex: 3, perk: .startShield,
               story: "Бу должен был спать всю зиму, но проспал целых три.",
               thanks: "Ой, я выспался! Обниму тебя пузырём!"),
        Friend(id: "penguin", name: "Пингвинёнок Тук", emoji: "🐧", worldIndex: 4, perk: .bigStart,
               story: "Тук хотел научиться летать и почти научился.",
               thanks: "Полетели быстрее ракеты!"),
        Friend(id: "panda", name: "Пандочка Тао", emoji: "🐼", worldIndex: 4, perk: .friendFinder,
               story: "Тао дружит со всеми и потому скучает сильнее всех.",
               thanks: "Я помогу найти всех-всех друзей!"),
        Friend(id: "koala", name: "Коала Соня", emoji: "🐨", worldIndex: 5, perk: .starKeys,
               story: "Соня — лучшая подруга Серой Дрёмы. Раньше они вместе пели колыбельные.",
               thanks: "Я знаю, где Дрёма прячет ключики!"),
        Friend(id: "puppy", name: "Щенок Тявка", emoji: "🐶", worldIndex: 5, perk: .secondWind,
               story: "Тявка лает на звёзды, чтобы они не гасли.",
               thanks: "Гав! Я не дам тебе уснуть!")
    ]

    static func find(_ id: String) -> Friend? {
        all.first { $0.id == id }
    }

    static func friends(inWorld index: Int) -> [Friend] {
        all.filter { $0.worldIndex == index % Worlds.all.count }
    }
}
