//
//  Save.swift
//  Весь прогресс: искры (валюта), рекорды, прокачка, команда, наряды, сказка, значки, задания, звёздное небо.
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

    private func int(_ key: String) -> Int { d.integer(forKey: "lumi2." + key) }
    private func setInt(_ key: String, _ value: Int) { d.set(value, forKey: "lumi2." + key) }

    // MARK: Валюта и статистика

    /// Искры — валюта игры.
    var lights: Int {
        get { int("sparks") }
        set { setInt("sparks", max(0, newValue)) }
    }

    var totalLights: Int { get { int("totalSparks") } set { setInt("totalSparks", newValue) } }
    var bestScore: Int { get { int("bestScore") } set { setInt("bestScore", newValue) } }
    var bestDistance: Int { get { int("bestDistance") } set { setInt("bestDistance", newValue) } }
    var totalDistance: Int { get { int("totalDistance") } set { setInt("totalDistance", newValue) } }
    var runs: Int { get { int("runs") } set { setInt("runs", newValue) } }
    var totalKills: Int { get { int("kills") } set { setInt("kills", newValue) } }
    var bossesBeaten: Int { get { int("bosses") } set { setInt("bosses", newValue) } }
    var bestCombo: Int { get { int("bestCombo") } set { setInt("bestCombo", max(bestCombo, newValue)) } }
    var powersUsed: Int { get { int("powers") } set { setInt("powers", newValue) } }
    var eventsSeen: Int { get { int("events") } set { setInt("events", newValue) } }
    var ultsUsed: Int { get { int("ults") } set { setInt("ults", newValue) } }
    var missionsDone: Int { get { int("missionsDone") } set { setInt("missionsDone", newValue) } }

    var bestWorldStep: Int {
        get { int("bestWorld") }
        set { setInt("bestWorld", max(bestWorldStep, newValue)) }
    }

    var chaptersUnlocked: Int {
        get { int("chapter") }
        set { setInt("chapter", max(chaptersUnlocked, newValue)) }
    }

    var prologueSeen: Bool {
        get { d.bool(forKey: "lumi2.prologue") }
        set { d.set(newValue, forKey: "lumi2.prologue") }
    }

    var hapticsOn: Bool {
        get { d.object(forKey: "lumi2.haptics") as? Bool ?? true }
        set { d.set(newValue, forKey: "lumi2.haptics") }
    }

    // MARK: Наборы

    private func stringSet(_ key: String) -> Set<String> { Set(d.stringArray(forKey: "lumi2." + key) ?? []) }
    private func setStringSet(_ value: Set<String>, _ key: String) { d.set(Array(value).sorted(), forKey: "lumi2." + key) }

    var rescuedFriends: Set<String> {
        get { stringSet("crew") }
        set { setStringSet(newValue, "crew") }
    }

    var unlockedCosmetics: Set<String> {
        get { stringSet("unlocked") }
        set { setStringSet(newValue, "unlocked") }
    }

    var badges: Set<String> {
        get { stringSet("badges") }
        set { setStringSet(newValue, "badges") }
    }

    // MARK: Прокачка

    func level(_ u: UpgradeKind) -> Int { min(u.maxLevel, int("up." + u.rawValue)) }

    @discardableResult
    func upgrade(_ u: UpgradeKind) -> Bool {
        let lvl = level(u)
        guard lvl < u.maxLevel else { return false }
        let price = u.cost(forLevel: lvl)
        guard lights >= price else { return false }
        lights -= price
        setInt("up." + u.rawValue, lvl + 1)
        return true
    }

    var totalUpgradeLevels: Int { UpgradeKind.allCases.reduce(0) { $0 + level($1) } }

    // MARK: Наряд

    var equippedColor: String {
        get { d.string(forKey: "lumi2.color") ?? Cosmetics.defaultColor }
        set { d.set(newValue, forKey: "lumi2.color") }
    }

    var equippedHat: String {
        get { d.string(forKey: "lumi2.hat") ?? Cosmetics.defaultHat }
        set { d.set(newValue, forKey: "lumi2.hat") }
    }

    var equippedTrail: String {
        get { d.string(forKey: "lumi2.trail") ?? Cosmetics.defaultTrail }
        set { d.set(newValue, forKey: "lumi2.trail") }
    }

    var companionID: String? {
        get { d.string(forKey: "lumi2.companion") }
        set { d.set(newValue, forKey: "lumi2.companion") }
    }

    func isUnlocked(_ c: Cosmetic) -> Bool { c.price == 0 || unlockedCosmetics.contains(c.id) }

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

    // MARK: Команда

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
            guard let data = d.data(forKey: "lumi2.canvas"),
                  let stars = try? JSONDecoder().decode([CanvasStar].self, from: data) else { return [] }
            return stars
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) { d.set(data, forKey: "lumi2.canvas") }
        }
    }

    // MARK: Дни

    static var todayKey: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    var canClaimGift: Bool { d.string(forKey: "lumi2.giftDay") != Save.todayKey }

    func claimGift() -> Int {
        guard canClaimGift else { return 0 }
        d.set(Save.todayKey, forKey: "lumi2.giftDay")
        let amount = 50 + Int.random(in: 0...5) * 10
        lights += amount
        return amount
    }

    // MARK: Ежедневные задания

    var missions: MissionBoard {
        get {
            if let data = d.data(forKey: "lumi2.missions"),
               let board = try? JSONDecoder().decode(MissionBoard.self, from: data),
               board.day == Save.todayKey {
                return board
            }
            let fresh = MissionBoard.generate(day: Save.todayKey)
            missions = fresh
            return fresh
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) { d.set(data, forKey: "lumi2.missions") }
        }
    }

    // MARK: Итог забега

    struct RunResult {
        var score: Int
        var distance: Int
        var sparks: Int
        var kills: Int
        var bosses: Int
        var bestCombo: Int
        var worldStep: Int
        var powers: Int
        var events: Int
        var dashes: Int
        var nearMisses: Int
        var ults: Int
        var crew: [Friend]
    }

    /// Сохраняет забег. Возвращает (новый рекорд очков?, выполненные задания).
    func record(_ r: RunResult) -> (Bool, [Mission]) {
        let isRecord = r.score > bestScore
        if isRecord { bestScore = r.score }
        bestDistance = max(bestDistance, r.distance)
        lights += r.sparks
        totalLights += r.sparks
        totalDistance += r.distance
        totalKills += r.kills
        bossesBeaten += r.bosses
        bestCombo = r.bestCombo
        powersUsed += r.powers
        eventsSeen += r.events
        ultsUsed += r.ults
        runs += 1
        bestWorldStep = r.worldStep

        var board = missions
        let done = board.apply(r)
        for m in done {
            lights += m.reward
            missionsDone += 1
        }
        missions = board
        return (isRecord, done)
    }
}
