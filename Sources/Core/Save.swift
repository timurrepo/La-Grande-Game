//
//  Save.swift
//  Весь прогресс игры: огоньки, друзья, наряды, сказки, значки, звёздное небо.
//

import Foundation

struct CanvasStar: Codable {
    var x: Double
    var y: Double
    var color: Int
    var size: Int
    var group: Int
}

final class Save {
    static let shared = Save()
    private let d = UserDefaults.standard
    private init() {}

    private enum Key {
        static let lights = "lumi.lights"
        static let totalLights = "lumi.totalLights"
        static let bestDistance = "lumi.bestDistance"
        static let totalDistance = "lumi.totalDistance"
        static let runs = "lumi.runs"
        static let friends = "lumi.friends"
        static let unlocked = "lumi.unlocked"
        static let color = "lumi.eqColor"
        static let hat = "lumi.eqHat"
        static let trail = "lumi.eqTrail"
        static let companion = "lumi.companion"
        static let chapter = "lumi.chapter"
        static let haptics = "lumi.haptics"
        static let badges = "lumi.badges"
        static let canvas = "lumi.canvas"
        static let giftDay = "lumi.giftDay"
        static let dremas = "lumi.dremas"
        static let powers = "lumi.powers"
        static let events = "lumi.events"
        static let bestWorld = "lumi.bestWorld"
        static let prologue = "lumi.prologueSeen"
    }

    // MARK: Числа

    var lights: Int {
        get { d.integer(forKey: Key.lights) }
        set { d.set(max(0, newValue), forKey: Key.lights) }
    }

    var totalLights: Int {
        get { d.integer(forKey: Key.totalLights) }
        set { d.set(newValue, forKey: Key.totalLights) }
    }

    var bestDistance: Int {
        get { d.integer(forKey: Key.bestDistance) }
        set { d.set(newValue, forKey: Key.bestDistance) }
    }

    var totalDistance: Int {
        get { d.integer(forKey: Key.totalDistance) }
        set { d.set(newValue, forKey: Key.totalDistance) }
    }

    var runs: Int {
        get { d.integer(forKey: Key.runs) }
        set { d.set(newValue, forKey: Key.runs) }
    }

    var dremasBefriended: Int {
        get { d.integer(forKey: Key.dremas) }
        set { d.set(newValue, forKey: Key.dremas) }
    }

    var powersUsed: Int {
        get { d.integer(forKey: Key.powers) }
        set { d.set(newValue, forKey: Key.powers) }
    }

    var eventsSeen: Int {
        get { d.integer(forKey: Key.events) }
        set { d.set(newValue, forKey: Key.events) }
    }

    /// Самый дальний мир за всё время (номер шага, считая с 0).
    var bestWorldStep: Int {
        get { d.integer(forKey: Key.bestWorld) }
        set { d.set(max(bestWorldStep, newValue), forKey: Key.bestWorld) }
    }

    /// Сколько сказок открыто (номер последней прочитанной главы).
    var chaptersUnlocked: Int {
        get { d.integer(forKey: Key.chapter) }
        set { d.set(max(chaptersUnlocked, newValue), forKey: Key.chapter) }
    }

    var prologueSeen: Bool {
        get { d.bool(forKey: Key.prologue) }
        set { d.set(newValue, forKey: Key.prologue) }
    }

    var hapticsOn: Bool {
        get { d.object(forKey: Key.haptics) as? Bool ?? true }
        set { d.set(newValue, forKey: Key.haptics) }
    }

    // MARK: Наборы

    private func stringSet(_ key: String) -> Set<String> {
        Set(d.stringArray(forKey: key) ?? [])
    }

    private func setStringSet(_ value: Set<String>, _ key: String) {
        d.set(Array(value).sorted(), forKey: key)
    }

    var rescuedFriends: Set<String> {
        get { stringSet(Key.friends) }
        set { setStringSet(newValue, Key.friends) }
    }

    var unlockedCosmetics: Set<String> {
        get { stringSet(Key.unlocked) }
        set { setStringSet(newValue, Key.unlocked) }
    }

    var badges: Set<String> {
        get { stringSet(Key.badges) }
        set { setStringSet(newValue, Key.badges) }
    }

    // MARK: Наряд Люми

    var equippedColor: String {
        get { d.string(forKey: Key.color) ?? Cosmetics.defaultColor }
        set { d.set(newValue, forKey: Key.color) }
    }

    var equippedHat: String {
        get { d.string(forKey: Key.hat) ?? Cosmetics.defaultHat }
        set { d.set(newValue, forKey: Key.hat) }
    }

    var equippedTrail: String {
        get { d.string(forKey: Key.trail) ?? Cosmetics.defaultTrail }
        set { d.set(newValue, forKey: Key.trail) }
    }

    var companionID: String? {
        get { d.string(forKey: Key.companion) }
        set { d.set(newValue, forKey: Key.companion) }
    }

    func isUnlocked(_ c: Cosmetic) -> Bool {
        c.price == 0 || unlockedCosmetics.contains(c.id)
    }

    @discardableResult
    func buy(_ c: Cosmetic) -> Bool {
        guard !isUnlocked(c), lights >= c.price else { return false }
        lights -= c.price
        var set = unlockedCosmetics
        set.insert(c.id)
        unlockedCosmetics = set
        return true
    }

    func equip(_ c: Cosmetic) {
        switch c.kind {
        case .color: equippedColor = c.id
        case .hat: equippedHat = c.id
        case .trail: equippedTrail = c.id
        }
    }

    func isEquipped(_ c: Cosmetic) -> Bool {
        switch c.kind {
        case .color: return equippedColor == c.id
        case .hat: return equippedHat == c.id
        case .trail: return equippedTrail == c.id
        }
    }

    // MARK: Друзья

    @discardableResult
    func rescue(_ friend: Friend) -> Bool {
        var set = rescuedFriends
        let isNew = !set.contains(friend.id)
        set.insert(friend.id)
        rescuedFriends = set
        if companionID == nil { companionID = friend.id }
        return isNew
    }

    var companion: Friend? {
        guard let id = companionID else { return nil }
        return Friends.find(id)
    }

    // MARK: Значки

    @discardableResult
    func award(_ badge: Badge) -> Bool {
        var set = badges
        guard !set.contains(badge.id) else { return false }
        set.insert(badge.id)
        badges = set
        lights += badge.reward
        return true
    }

    // MARK: Звёздное небо

    var canvasStars: [CanvasStar] {
        get {
            guard let data = d.data(forKey: Key.canvas),
                  let stars = try? JSONDecoder().decode([CanvasStar].self, from: data) else { return [] }
            return stars
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                d.set(data, forKey: Key.canvas)
            }
        }
    }

    // MARK: Ежедневный подарок

    private static var todayKey: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    var canClaimGift: Bool {
        d.string(forKey: Key.giftDay) != Save.todayKey
    }

    func claimGift() -> Int {
        guard canClaimGift else { return 0 }
        d.set(Save.todayKey, forKey: Key.giftDay)
        let amount = 30 + Int.random(in: 0...4) * 10
        lights += amount
        return amount
    }

    // MARK: Итог полёта

    struct RunResult {
        var distance: Int
        var lights: Int
        var friends: [Friend]
        var worldStep: Int
        var dremas: Int
        var powers: Int
        var events: Int
    }

    /// Возвращает true, если поставлен новый рекорд дальности.
    @discardableResult
    func record(_ r: RunResult) -> Bool {
        let isRecord = r.distance > bestDistance
        if isRecord { bestDistance = r.distance }
        lights += r.lights
        totalLights += r.lights
        totalDistance += r.distance
        runs += 1
        dremasBefriended += r.dremas
        powersUsed += r.powers
        eventsSeen += r.events
        bestWorldStep = r.worldStep
        return isRecord
    }
}
