//
//  GameScene.swift
//  Главный бой: автострельба, рывки, супер-удар, комбо, «впритык», бонусы, союзники,
//  неожиданные события, боссы, воскрешение и бесконечная смена миров.
//

import SpriteKit
import UIKit

final class GameScene: SKScene {
    private enum State { case story, playing, paused, reviveOffer, over }

    // MARK: - Узлы

    private var state: State = .story
    private let worldLayer = SKNode()
    private var background: WorldBackground!
    private let lumi = Lumi()
    private let trail = FriendTrail()
    private var hud: GameHUD!
    private var director: Director!
    private var boss: Boss?
    private var darkness: SKSpriteNode?
    private var overlay: SKNode?
    private var story: StoryOverlay?

    private var enemies: [Enemy] = []
    private var bullets: [Bullet] = []
    private var pickups: [Pickup] = []
    private var meteors: [Meteor] = []
    private var lasers: [LaserGate] = []

    // MARK: - Характеристики (прокачка + союзник)

    private let startStep: Int
    private var companion: Friend?
    private var perk: Perk? { companion?.perk }
    private var damage: CGFloat = 1
    private var fireInterval: TimeInterval = 0.2
    private var maxHearts = 3
    private var magnetBase: CGFloat = 60
    private var dashCooldownMax: TimeInterval = 2.6
    private var ultGain: CGFloat = 1
    private var pierce = 0
    private var critChance = 0.0
    private var bossDamageMul: CGFloat = 1
    private var sparkMul: CGFloat = 1
    private var powerMul: Double = 1
    private var freeRevive = false

    // MARK: - Состояние забега

    private var lastTime: TimeInterval = 0
    private var hearts = 3
    private var score = 0
    private var meters: CGFloat = 0
    private var runSparks = 0
    private var kills = 0
    private var bossesBeaten = 0
    private var combo = 0
    private var bestCombo = 0
    private var comboTimer: TimeInterval = 0
    private let comboWindow: TimeInterval = 2.2
    private var nearMisses = 0
    private var dashes = 0
    private var ults = 0
    private var powersUsed = 0
    private var eventsCount = 0
    private var revives = 0
    private var crewThisRun: [Friend] = []
    private var ultCharge: CGFloat = 0
    private var distanceScoreAcc: CGFloat = 0

    private var fireTimer: TimeInterval = 0
    private var invulnTimer: TimeInterval = 0
    private var dashCooldown: TimeInterval = 0
    private var dashTimer: TimeInterval = 0
    private var tripleTimer: TimeInterval = 0
    private var laserTimer: TimeInterval = 0
    private var magnetTimer: TimeInterval = 0
    private var slowTimer: TimeInterval = 0
    private var rocketTimer: TimeInterval = 0
    private var hasShield = false
    private var turboTimer: TimeInterval = 0
    private var goldRushTimer: TimeInterval = 0
    private var activeEvent: EventKind?
    private var eventTime: TimeInterval = 0
    private var eventTick: TimeInterval = 0
    private var nightTimer: TimeInterval = 0
    private var shake: CGFloat = 0
    private var tilt: CGFloat = 0

    private var multiplier: Int { min(10, 1 + combo / 5) }
    private var arena: CGRect { CGRect(origin: .zero, size: size) }
    private var insets: UIEdgeInsets { SafeArea.insets(view) }

    // MARK: - Управление

    private var activeTouch: UITouch?
    private var touchOffset: CGPoint = .zero
    private var target: CGPoint?
    private var lastTouchPoint: CGPoint = .zero
    private var lastTouchTime: TimeInterval = 0

    init(size: CGSize, startStep: Int) {
        self.startStep = max(0, startStep)
        super.init(size: size)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Подготовка

    override func didMove(to view: SKView) {
        Layout.update(for: size)
        backgroundColor = Palette.background
        companion = Save.shared.companion
        computeStats()
        director = Director(startStep: startStep, perk: perk)

        background = WorldBackground(size: size, world: director.world)
        addChild(background)
        addChild(worldLayer)

        trail.zPosition = Z.companions
        worldLayer.addChild(trail)
        if let c = companion { trail.setFriends([c.emoji]) }

        lumi.position = CGPoint(x: size.width / 2, y: size.height * 0.22)
        worldLayer.addChild(lumi)
        lumi.applyCurrentLook(trailTarget: worldLayer)

        hud = GameHUD(onPause: { [weak self] in self?.togglePause() },
                      onUlt: { [weak self] in self?.fireUlt() })
        addChild(hud)
        hud.layout(size: size, insets: insets)
        hud.setWorld(director.world, loop: director.loop)
        hud.setHearts(hearts, max: maxHearts)
        hud.setSparks(0)
        hud.setScore(0)

        if perk == .startShield { setShield(true) }

        NotificationCenter.default.addObserver(self, selector: #selector(themeChanged),
                                               name: Theme.didChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appWillResign),
                                               name: UIApplication.willResignActiveNotification, object: nil)
        beginWithStory()
    }

    private func computeStats() {
        let s = Save.shared
        damage = 1 + 0.2 * CGFloat(s.level(.damage))
        fireInterval = 0.2 * pow(0.92, Double(s.level(.fireRate)))
        maxHearts = 3 + s.level(.hearts)
        magnetBase = 60 + 25 * CGFloat(s.level(.magnet))
        dashCooldownMax = 2.6 * pow(0.86, Double(s.level(.dash)))
        ultGain = 1 + 0.15 * CGFloat(s.level(.ult))
        switch perk {
        case .some(.extraHeart): maxHearts += 1
        case .some(.rapidFire): fireInterval *= 0.8
        case .some(.magnet): magnetBase *= 2.2
        case .some(.dashMaster): dashCooldownMax *= 0.5
        case .some(.ultCharger): ultGain *= 1.5
        case .some(.heavyShots): pierce = 2
        case .some(.critChance): critChance = 0.2
        case .some(.bossHunter): bossDamageMul = 1.5
        case .some(.sparkBonus): sparkMul = 1.25
        case .some(.longPowers): powerMul = 1.5
        case .some(.revive): freeRevive = true
        default: break
        }
        hearts = maxHearts
    }

    override func willMove(from view: SKView) {
        NotificationCenter.default.removeObserver(self)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard view != nil, background != nil else { return }
        Layout.update(for: size)
        background.resize(size)
        hud.layout(size: size, insets: insets)
    }

    @objc private func themeChanged() {
        backgroundColor = Palette.background
        background.refreshTheme()
        hud.refreshTheme()
        lumi.applyCurrentLook(trailTarget: worldLayer)
        if state == .paused {
            overlay?.removeFromParent()
            showPause()
        }
    }

    @objc private func appWillResign() {
        if state == .playing { togglePause() }
    }

    private func beginWithStory() {
        let save = Save.shared
        var chapters: [Chapter] = []
        if !save.prologueSeen { chapters.append(Story.prologue) }
        let number = Story.chapterNumber(forStep: director.step)
        if save.chaptersUnlocked < number { chapters.append(Story.chapter(number)) }
        if chapters.isEmpty {
            startPlaying()
        } else {
            showChapters(chapters) { [weak self] in
                Save.shared.prologueSeen = true
                self?.startPlaying()
            }
        }
    }

    private func showChapters(_ chapters: [Chapter], completion: @escaping () -> Void) {
        guard let first = chapters.first else {
            completion()
            return
        }
        state = .story
        let rest = Array(chapters.dropFirst())
        let node = StoryOverlay(chapter: first, size: size, finalButton: rest.isEmpty ? "В БОЙ! ⚔️" : "Дальше ▶") { [weak self] in
            self?.story = nil
            if first.number == 0 { Save.shared.prologueSeen = true }
            self?.showChapters(rest, completion: completion)
        }
        addChild(node)
        story = node
    }

    private func startPlaying() {
        state = .playing
        lastTime = 0
        let w = director.world
        banner(w.name.uppercased(), sub: w.tagline, emoji: w.emoji, color: w.accent)
        if let c = companion {
            run(.sequence([.wait(forDuration: 2.4), .run { [weak self] in
                self?.banner("\(c.name) в команде", sub: c.perk.text, emoji: c.emoji, color: Palette.mint)
            }]))
        }
    }

    private func banner(_ title: String, sub: String?, emoji: String?, color: SKColor) {
        addChild(Popups.banner(title, subtitle: sub, emoji: emoji, in: size, color: color))
    }

    private func popup(_ text: String, at p: CGPoint, color: SKColor, size: CGFloat = 16) {
        worldLayer.addChild(Popups.floating(text, at: p, color: color, size: size))
    }

    // MARK: - Игровой цикл

    override func update(_ currentTime: TimeInterval) {
        let dt: TimeInterval = lastTime == 0 ? 1.0 / 60.0 : min(currentTime - lastTime, 1.0 / 30.0)
        lastTime = currentTime
        switch state {
        case .playing:
            step(dt: dt)
        case .over, .reviveOffer:
            background.update(dt: dt, scroll: CGFloat(dt) * 40 * Layout.scale)
        case .story, .paused:
            break
        }
    }

    private func step(dt: TimeInterval) {
        let s = Layout.scale
        tickTimers(dt: dt)

        let worldDt = slowTimer > 0 ? dt * 0.45 : dt
        let boost: CGFloat = rocketTimer > 0 ? 2.2 : (turboTimer > 0 ? 1.6 : 1)
        let scroll = 260 * s * director.speedMultiplier * boost * CGFloat(worldDt)
        meters += scroll / (10 * s)
        distanceScoreAcc += scroll / (10 * s)
        if distanceScoreAcc >= 10 {
            distanceScoreAcc -= 10
            score += turboTimer > 0 ? 2 : 1
        }

        moveLumi(dt: dt)
        firePlayer(dt: dt)

        background.update(dt: worldDt, scroll: scroll)
        let out = director.update(dt: worldDt, meters: scroll / (10 * s), bounds: arena,
                                  eventsAllowed: activeEvent == nil && boss == nil)
        for e in out.enemies { addEnemy(e) }
        for p in out.pickups { addPickup(p) }
        if let e = out.event { startEvent(e) }
        if out.startBoss { startBoss() }

        updateEvent(dt: worldDt)
        updateBoss(dt: worldDt)

        let magnet = (magnetTimer > 0 || rocketTimer > 0 ? 260 * s : magnetBase * s)
        let ctx = ThingContext(lumiPosition: lumi.position, bounds: arena, magnetRadius: magnet)

        for e in enemies where !e.isGone {
            for shot in e.think(dt: worldDt, lumi: lumi.position, bounds: arena) { spawnEnemyBullet(shot) }
            e.update(dt: worldDt, scroll: scroll, ctx: ctx)
            if e.isOutside(arena) { e.vanish(pop: false) }
        }
        for b in bullets where !b.dead {
            b.update(dt: b.isPlayer ? dt : worldDt)
            if b.isOutside(arena) {
                b.dead = true
                b.removeFromParent()
            }
        }
        for p in pickups where !p.isGone {
            p.update(dt: dt, scroll: scroll, ctx: ctx)
            if p.isOutside(arena) { p.vanish(pop: false) }
        }
        for m in meteors where !m.isGone {
            m.update(dt: worldDt, scroll: scroll, ctx: ctx)
            if m.isOutside(arena) { m.vanish(pop: false) }
        }

        collide()

        enemies.removeAll { $0.isGone }
        bullets.removeAll { $0.dead }
        pickups.removeAll { $0.isGone }
        meteors.removeAll { $0.isGone }
        lasers.removeAll { $0.finished || $0.parent == nil }

        trail.update(lumiPosition: lumi.position, scroll: scroll)
        lumi.update(dt: dt, tilt: tilt, rainbowMode: rocketTimer > 0 || dashTimer > 0)
        updateShake(dt: dt)
        refreshHUD()
    }

    private func tickTimers(dt: TimeInterval) {
        invulnTimer = max(0, invulnTimer - dt)
        dashCooldown = max(0, dashCooldown - dt)
        dashTimer = max(0, dashTimer - dt)
        tripleTimer = max(0, tripleTimer - dt)
        laserTimer = max(0, laserTimer - dt)
        magnetTimer = max(0, magnetTimer - dt)
        slowTimer = max(0, slowTimer - dt)
        rocketTimer = max(0, rocketTimer - dt)
        turboTimer = max(0, turboTimer - dt)
        goldRushTimer = max(0, goldRushTimer - dt)
        if comboTimer > 0 {
            comboTimer -= dt
            if comboTimer <= 0 { endCombo() }
        }
    }

    private func moveLumi(dt: TimeInterval) {
        let s = Layout.scale
        let minX = arena.minX + 22 * s
        let maxX = arena.maxX - 22 * s
        let minY = arena.minY + max(insets.bottom, 10) + 50 * s
        let maxY = arena.maxY * 0.7
        let oldX = lumi.position.x
        var pos = lumi.position
        if dashTimer <= 0, let t = target {
            let f = CGFloat(min(1, dt * 18))
            pos = pos.lerp(to: t, f)
        }
        pos.x = pos.x.clamped(minX, maxX)
        pos.y = pos.y.clamped(minY, maxY)
        lumi.position = pos
        let vx = (pos.x - oldX) / CGFloat(max(dt, 0.001))
        tilt = (-vx / (1500 * s)).clamped(-0.45, 0.45)
    }

    // MARK: - Стрельба

    private func firePlayer(dt: TimeInterval) {
        fireTimer -= dt
        let laser = laserTimer > 0
        let interval = laser ? 0.05 : fireInterval
        guard fireTimer <= 0 else { return }
        fireTimer = interval
        let color = laser ? Palette.sky : lumi.mainColor
        let dmg = laser ? damage * 0.6 : damage
        let p = laser ? 6 : pierce
        var angles: [CGFloat] = [.pi / 2]
        if tripleTimer > 0 && !laser { angles = [.pi / 2 - 0.2, .pi / 2, .pi / 2 + 0.2] }
        for a in angles {
            let b = Bullet.player(angle: a, damage: dmg, color: color, pierce: p)
            b.position = lumi.position + CGPoint(x: 0, y: 24 * Layout.scale)
            worldLayer.addChild(b)
            bullets.append(b)
        }
    }

    private func spawnEnemyBullet(_ shot: Shot) {
        let b = Bullet.enemy(velocity: shot.velocity, big: shot.big)
        b.position = shot.origin
        worldLayer.addChild(b)
        bullets.append(b)
    }

    private func addEnemy(_ e: Enemy) {
        worldLayer.addChild(e)
        enemies.append(e)
    }

    private func addPickup(_ p: Pickup) {
        worldLayer.addChild(p)
        pickups.append(p)
    }

    // MARK: - Столкновения

    private var untouchable: Bool { invulnTimer > 0 || dashTimer > 0 || rocketTimer > 0 }

    private func collide() {
        let lp = lumi.position
        let lr = lumi.radius

        // Пули игрока
        for b in bullets where b.isPlayer && !b.dead {
            for e in enemies where !e.isGone && !b.hitIDs.contains(ObjectIdentifier(e)) {
                let r = e.radius + b.radius
                if abs(b.position.x - e.position.x) < r && b.position.distance(to: e.position) < r {
                    b.hitIDs.insert(ObjectIdentifier(e))
                    hitEnemy(e, damage: rollDamage(b.damage), at: b.position)
                    if b.pierceLeft > 0 {
                        b.pierceLeft -= 1
                    } else {
                        b.dead = true
                        b.removeFromParent()
                        break
                    }
                }
            }
            if !b.dead, let boss = boss, boss.hasArrived, !boss.isDefeated,
               b.position.distance(to: boss.position) < boss.radius + b.radius {
                b.dead = true
                b.removeFromParent()
                hitBoss(rollDamage(b.damage) * bossDamageMul, at: b.position)
            }
        }

        guard state == .playing else { return }

        // Пули врагов и «впритык»
        for b in bullets where !b.isPlayer && !b.dead {
            let d = b.position.distance(to: lp)
            if d < b.radius + lr * 0.75 {
                if untouchable { continue }
                b.dead = true
                b.removeFromParent()
                takeHit()
                if state != .playing { return }
            } else if !b.grazed && d < b.radius + lr + 20 * Layout.scale {
                b.grazed = true
                nearMiss(at: b.position)
            }
        }

        // Тараны, рывок-атака
        for e in enemies where !e.isGone {
            if e.position.distance(to: lp) < e.radius + lr * 0.8 {
                if dashTimer > 0 || rocketTimer > 0 {
                    hitEnemy(e, damage: damage * 4, at: e.position)
                } else if invulnTimer <= 0 {
                    killEnemy(e, byPlayer: false)
                    takeHit()
                    if state != .playing { return }
                }
            }
        }

        if let boss = boss, boss.isCharging, !untouchable, boss.position.distance(to: lp) < boss.radius * 0.8 + lr {
            takeHit()
            if state != .playing { return }
        }

        for m in meteors where !m.isGone {
            if m.position.distance(to: lp) < m.radius + lr * 0.8 && !untouchable {
                m.vanish()
                worldLayer.addChild(FX.burst(at: m.position, color: SKColor(hex: 0xFF7A2E), count: 20))
                takeHit()
                if state != .playing { return }
            }
        }

        for l in lasers where l.hits(lp, radius: lr) && !untouchable {
            takeHit()
            if state != .playing { return }
        }

        for p in pickups where !p.isGone {
            if p.position.distance(to: lp) < p.radius + lr + 6 * Layout.scale {
                collect(p)
            }
        }
    }

    private func rollDamage(_ base: CGFloat) -> CGFloat {
        Double.chance(critChance) ? base * 3 : base
    }

    private func hitEnemy(_ e: Enemy, damage: CGFloat, at p: CGPoint) {
        if e.applyDamage(damage) {
            killEnemy(e, byPlayer: true)
        } else if Int.random(in: 0..<3) == 0 {
            worldLayer.addChild(FX.burst(at: p, color: e.color, count: 5, power: 0.5))
        }
    }

    private func killEnemy(_ e: Enemy, byPlayer: Bool) {
        guard !e.isGone else { return }
        e.vanish()
        let big = e.kind == .bronya || e.kind == .golden
        worldLayer.addChild(FX.burst(at: e.position, color: e.color, count: big ? 50 : 22, power: big ? 1.5 : 1))
        guard byPlayer else { return }

        kills += 1
        combo += 1
        bestCombo = max(bestCombo, combo)
        comboTimer = comboWindow
        let gained = e.scoreValue * multiplier * (turboTimer > 0 ? 2 : 1)
        score += gained
        addUlt(0.035)
        if combo >= 5 { popup("+\(gained)", at: e.position, color: Palette.sun, size: 14) }
        if combo > 0 && combo % 15 == 0 {
            popup("КОМБО \(combo)!", at: lumi.position + CGPoint(x: 0, y: 60 * Layout.scale), color: Palette.berry, size: 26)
            if combo % 30 == 0 {
                banner(Story.bipCombo.randomElement() ?? "", sub: nil, emoji: "🤖", color: Palette.sky)
            }
            Haptics.light()
        }

        var drops = e.sparkValue
        if goldRushTimer > 0 { drops *= 3 }
        for _ in 0..<min(drops, 14) {
            let sp = Pickup(kind: .spark(drops > 14 ? 3 : 1), tint: director.world.accent)
            sp.position = e.position
            sp.velocity = CGVector(dx: CGFloat.rand(-120, 120) * Layout.scale, dy: CGFloat.rand(40, 220) * Layout.scale)
            addPickup(sp)
        }
        let heartChance = e.kind == .bronya ? 0.18 : 0.012
        if hearts < maxHearts && Double.chance(heartChance) {
            let h = Pickup(kind: .heart, tint: Palette.berry)
            h.position = e.position
            addPickup(h)
        }
        if e.kind == .golden {
            let c = Pickup(kind: .chest, tint: Palette.sun)
            c.position = e.position
            addPickup(c)
            banner("ЗОЛОТОЙ ЗЕВУН ПОЙМАН!", sub: nil, emoji: "🤑", color: Palette.sun)
            Haptics.success()
        }
        if big { addShake(7) } else { addShake(2) }
    }

    private func endCombo() {
        if combo >= 10 {
            popup("Комбо \(combo)!", at: lumi.position + CGPoint(x: 0, y: 50 * Layout.scale), color: Palette.textSoft, size: 15)
        }
        combo = 0
        comboTimer = 0
    }

    private func nearMiss(at p: CGPoint) {
        nearMisses += 1
        score += 20 * multiplier
        addUlt(0.015)
        comboTimer = max(comboTimer, 0.8)
        if nearMisses % 3 == 1 {
            popup("ВПРИТЫК! +\(20 * multiplier)", at: p, color: Palette.sky, size: 13)
        }
    }

    private func takeHit() {
        if hasShield {
            setShield(false)
            invulnTimer = 0.8
            worldLayer.addChild(FX.ring(at: lumi.position, color: Palette.mint, radius: 100 * Layout.scale))
            clearEnemyBullets(near: lumi.position, radius: 130 * Layout.scale)
            Haptics.light()
            return
        }
        hearts -= 1
        invulnTimer = 1.5
        endCombo()
        hud.setHearts(hearts, max: maxHearts)
        lumi.flashMood(.ouch, for: 0.9)
        lumi.wobble()
        addChild(FX.flash(size: size, color: Palette.berry, alpha: 0.35))
        worldLayer.addChild(FX.burst(at: lumi.position, color: Palette.berry, count: 20))
        clearEnemyBullets(near: lumi.position, radius: 150 * Layout.scale)
        addShake(12)
        Haptics.bump()
        lumi.run(.repeat(.sequence([.fadeAlpha(to: 0.3, duration: 0.1), .fadeAlpha(to: 1, duration: 0.1)]), count: 7))
        if hearts == 1 {
            popup(Story.bipLow.randomElement() ?? "", at: lumi.position + CGPoint(x: 0, y: 60 * Layout.scale), color: Palette.berry, size: 15)
        } else if hearts > 1 && Double.chance(0.4) {
            popup(Story.bipHurt.randomElement() ?? "", at: lumi.position + CGPoint(x: 0, y: 60 * Layout.scale), color: Palette.textSoft, size: 13)
        }
        if hearts <= 0 { outOfHearts() }
    }

    private func clearEnemyBullets(near p: CGPoint, radius: CGFloat) {
        for b in bullets where !b.isPlayer && !b.dead && b.position.distance(to: p) < radius {
            b.dead = true
            worldLayer.addChild(FX.burst(at: b.position, color: Palette.sky, count: 4, power: 0.4))
            b.removeFromParent()
        }
    }

    private func setShield(_ on: Bool) {
        hasShield = on
        lumi.setShield(on)
    }

    // MARK: - Подбор

    private func collect(_ p: Pickup) {
        p.vanish()
        let pos = p.position
        switch p.kind {
        case .spark(let v):
            let amount = Int((CGFloat(v) * sparkMul).rounded(.up))
            runSparks += amount
            score += 2 * v
            if v > 1 { popup("+\(amount) ✨", at: pos, color: Palette.sun, size: 16) }
        case .power(let kind):
            activatePower(kind)
        case .heart:
            hearts = min(maxHearts, hearts + 1)
            hud.setHearts(hearts, max: maxHearts)
            worldLayer.addChild(FX.hearts(at: pos))
            popup("+❤️", at: pos, color: Palette.berry, size: 20)
            Haptics.success()
        case .crew(let f):
            rescue(f, at: pos)
        case .chest:
            worldLayer.addChild(FX.confetti(at: pos, count: 50))
            let amount = Int.random(in: 40...80)
            runSparks += amount
            popup("+\(amount) ✨", at: pos, color: Palette.sun, size: 24)
            activatePower(PowerKind.allCases.randomElement() ?? .triple)
            Haptics.success()
        }
    }

    private func activatePower(_ kind: PowerKind) {
        powersUsed += 1
        let t = kind.duration * powerMul
        switch kind {
        case .triple: tripleTimer = t
        case .laser: laserTimer = t
        case .shield: setShield(true)
        case .magnet: magnetTimer = t
        case .slowmo: slowTimer = t
        case .rocket: rocketTimer = t
        }
        worldLayer.addChild(FX.ring(at: lumi.position, color: kind.color, radius: 90 * Layout.scale))
        popup("\(kind.emoji) \(kind.title)", at: lumi.position + CGPoint(x: 0, y: 55 * Layout.scale), color: kind.color, size: 19)
        lumi.flashMood(.wow)
        Haptics.light()
    }

    private func rescue(_ f: Friend, at pos: CGPoint) {
        let isNew = Save.shared.rescue(f)
        crewThisRun.append(f)
        trail.addFriend(f.emoji, from: pos)
        trail.cheer()
        worldLayer.addChild(FX.hearts(at: pos))
        worldLayer.addChild(FX.burst(at: pos, color: Palette.mint, count: 26))
        let reward = isNew ? 50 : 15
        runSparks += reward
        score += isNew ? 500 : 100
        Haptics.success()
        if isNew {
            banner("\(f.name) спасён!", sub: f.thanks, emoji: f.emoji, color: Palette.mint)
        } else {
            popup("\(f.emoji) +\(reward) ✨", at: pos, color: Palette.mint, size: 18)
        }
    }

    // MARK: - Рывок и супер-удар

    private func tryDash(direction: CGPoint) {
        guard dashCooldown <= 0, state == .playing else { return }
        dashes += 1
        dashCooldown = dashCooldownMax
        dashTimer = 0.22
        invulnTimer = max(invulnTimer, 0.3)
        let s = Layout.scale
        let dir = direction.normalized
        var end = lumi.position + dir * (150 * s)
        end.x = end.x.clamped(arena.minX + 22 * s, arena.maxX - 22 * s)
        end.y = end.y.clamped(arena.minY + 60 * s, arena.maxY * 0.7)
        let ghost = SKLabelNode.emoji("💨", size: 34 * s)
        ghost.position = lumi.position
        ghost.zPosition = Z.effects
        worldLayer.addChild(ghost)
        ghost.run(.sequence([.group([.fadeOut(withDuration: 0.3), .scale(to: 1.6, duration: 0.3)]), .removeFromParent()]))
        lumi.run(.move(to: end, duration: 0.18))
        target = end
        touchOffset = end - lastTouchPoint
        lumi.bounce()
        Haptics.light()
    }

    private func addUlt(_ amount: CGFloat) {
        ultCharge = min(1, ultCharge + amount * ultGain)
    }

    private func fireUlt() {
        guard state == .playing, ultCharge >= 1 else { return }
        ultCharge = 0
        ults += 1
        let s = Layout.scale
        worldLayer.addChild(FX.ring(at: lumi.position, color: Palette.sun, radius: max(size.width, size.height) * 1.2, duration: 0.6))
        worldLayer.addChild(FX.ring(at: lumi.position, color: .white, radius: max(size.width, size.height), duration: 0.45))
        addChild(FX.flash(size: size, color: .white, alpha: 0.6))
        for b in bullets where !b.isPlayer && !b.dead {
            b.dead = true
            runSparks += 1
            b.removeFromParent()
        }
        for e in enemies where !e.isGone {
            hitEnemy(e, damage: damage * 12, at: e.position)
        }
        if let b = boss, b.hasArrived, !b.isDefeated {
            hitBoss(b.maxHP * 0.1, at: b.position)
        }
        slowTimer = max(slowTimer, 0.6)
        invulnTimer = max(invulnTimer, 1)
        popup("СУПЕР-УДАР!", at: lumi.position + CGPoint(x: 0, y: 70 * s), color: Palette.sun, size: 30)
        addShake(20)
        Haptics.success()
    }

    // MARK: - События

    private func startEvent(_ e: EventKind) {
        activeEvent = e
        eventTime = e.duration
        eventTick = 0
        eventsCount += 1
        banner(e.title, sub: nil, emoji: e.emoji, color: director.world.accent)
        Haptics.warning()
        let s = Layout.scale

        switch e {
        case .ambush:
            for side in [0, 1] {
                for i in 0..<3 {
                    let x = side == 0 ? arena.minX + 40 * s + CGFloat(i) * 50 * s : arena.maxX - 40 * s - CGFloat(i) * 50 * s
                    let kind: EnemyKind = i == 1 ? .plevun : .taran
                    addEnemy(director.make(kind, x: x, yOffset: CGFloat(i) * 40, bounds: arena))
                }
            }
        case .goldenZevun:
            let g = director.make(.golden, x: arena.midX, bounds: arena)
            addEnemy(g)
        case .turbo:
            turboTimer = e.duration
        case .blackout:
            startNight()
        case .goldRush:
            goldRushTimer = e.duration
        case .laserGrid:
            let ys: [CGFloat] = [0.25, 0.45, 0.35, 0.55, 0.3]
            for (i, frac) in ys.enumerated() {
                let gate = LaserGate(y: arena.minY + arena.height * frac, width: size.width, delay: Double(i) * 1.2)
                worldLayer.addChild(gate)
                lasers.append(gate)
            }
        case .broadcast:
            let lines = [
                "Граф: «Люми, у меня для тебя сюрприз. Это засада»",
                "Граф: «Скука — это стиль жизни!»",
                "Граф: «Я отключил тебе Wi-Fi. Шутка. Или нет?»",
                "Граф: «Мои Зевуны идут. Медленно. Потому что им лень»"
            ]
            run(.sequence([.wait(forDuration: 1.3), .run { [weak self] in
                guard let self = self else { return }
                self.banner(lines.randomElement() ?? "", sub: nil, emoji: "🎩", color: Palette.lavender)
                for i in 0..<5 {
                    self.addEnemy(self.director.make(.zevun, x: self.director.randomX(self.arena), yOffset: CGFloat(i) * 50, bounds: self.arena))
                }
            }]))
        case .meteorShower, .sparkRain:
            break
        }
    }

    private func updateEvent(dt: TimeInterval) {
        if nightTimer > 0 {
            nightTimer -= dt
            darkness?.position = lumi.position
            if nightTimer <= 0 { endNight() }
        }
        guard let e = activeEvent else { return }
        eventTime -= dt
        eventTick += dt
        let s = Layout.scale
        switch e {
        case .meteorShower:
            if eventTick > 0.55 {
                eventTick = 0
                let x = CGFloat.rand(arena.minX + 30 * s, arena.maxX - 30 * s)
                let warn = SKLabelNode.make("⚠️", size: 30 * s, color: Palette.berry, font: Fonts.title)
                warn.position = CGPoint(x: x, y: arena.maxY - 120 * s)
                warn.zPosition = Z.hud - 1
                worldLayer.addChild(warn)
                warn.run(.sequence([.repeat(.sequence([.fadeOut(withDuration: 0.1), .fadeIn(withDuration: 0.1)]), count: 3),
                                    .removeFromParent()]))
                run(.sequence([.wait(forDuration: 0.6), .run { [weak self] in
                    guard let self = self, self.state == .playing else { return }
                    let m = Meteor(at: x, top: self.arena.maxY + 40 * s)
                    self.worldLayer.addChild(m)
                    self.meteors.append(m)
                }]))
            }
        case .sparkRain:
            if eventTick > 0.08 {
                eventTick = 0
                let p = Pickup(kind: .spark(Double.chance(0.15) ? 5 : 1), tint: Palette.rainbow.randomElement() ?? Palette.sun)
                p.position = CGPoint(x: CGFloat.rand(arena.minX + 20 * s, arena.maxX - 20 * s), y: arena.maxY + 20 * s)
                p.velocity = CGVector(dx: 0, dy: -200 * s)
                addPickup(p)
            }
        default:
            break
        }
        if eventTime <= 0 && nightTimer <= 0 { activeEvent = nil }
    }

    private func startNight() {
        nightTimer = EventKind.blackout.duration
        let side = max(size.width, size.height) * 3.2
        let dark = SKSpriteNode(texture: TextureFactory.spotlight, size: CGSize(width: side, height: side))
        dark.zPosition = Z.darkness
        dark.position = lumi.position
        dark.alpha = 0
        dark.run(.fadeAlpha(to: 0.92, duration: 0.6))
        worldLayer.addChild(dark)
        darkness = dark
    }

    private func endNight() {
        darkness?.run(.sequence([.fadeOut(withDuration: 0.6), .removeFromParent()]))
        darkness = nil
        nightTimer = 0
    }

    // MARK: - Босс

    private func startBoss() {
        let b = Boss(step: director.step, difficulty: director.difficulty)
        b.position = CGPoint(x: arena.midX, y: arena.maxY + 160 * Layout.scale)
        worldLayer.addChild(b)
        boss = b
        hud.showBoss(name: b.info.name)
        if darkness != nil { endNight() }
        banner("БОСС: \(b.info.name)", sub: b.info.taunt, emoji: b.info.emoji, color: Palette.berry)
        addShake(10)
        Haptics.warning()
    }

    private func updateBoss(dt: TimeInterval) {
        guard let b = boss else { return }
        let out = b.update(dt: dt, lumi: lumi.position, bounds: arena)
        for s in out.shots { spawnEnemyBullet(s) }
        for p in out.summons {
            let m = Enemy(kind: .mini, difficulty: director.difficulty)
            m.position = p
            m.originX = p.x
            let dir = (lumi.position - p).normalized
            m.setDash(CGVector(dx: dir.x * 260 * Layout.scale, dy: dir.y * 260 * Layout.scale))
            addEnemy(m)
        }
        hud.setBossHP(b.hp / b.maxHP)
    }

    private func hitBoss(_ amount: CGFloat, at p: CGPoint) {
        guard let b = boss else { return }
        addUlt(0.004)
        score += 2
        if Int.random(in: 0..<4) == 0 {
            worldLayer.addChild(FX.burst(at: p, color: b.info.color, count: 5, power: 0.5))
        }
        if b.applyDamage(amount) { bossDefeated(b) }
    }

    private func bossDefeated(_ b: Boss) {
        bossesBeaten += 1
        hud.setBossHP(0)
        for bullet in bullets where !bullet.isPlayer && !bullet.dead {
            bullet.dead = true
            bullet.removeFromParent()
        }
        banner(b.info.defeat, sub: nil, emoji: b.info.emoji, color: Palette.sun)
        addShake(25)
        Haptics.success()
        invulnTimer = 3
        let bonus = 2000 * director.loop * multiplier
        score += bonus
        let pos = b.position
        for i in 0..<8 {
            let off = CGPoint(x: CGFloat.rand(-80, 80) * Layout.scale, y: CGFloat.rand(-80, 80) * Layout.scale)
            worldLayer.run(.sequence([.wait(forDuration: Double(i) * 0.1), .run { [weak self] in
                self?.worldLayer.addChild(FX.burst(at: pos + off, color: b.info.color, count: 40, power: 1.8))
            }]))
        }
        b.explode { [weak self] in
            guard let self = self else { return }
            self.boss = nil
            self.hud.hideBoss()
            self.worldLayer.addChild(FX.confetti(at: pos, count: 120))
            self.popup("+\(bonus)", at: pos, color: Palette.sun, size: 34)
            for _ in 0..<30 {
                let sp = Pickup(kind: .spark(2), tint: Palette.sun)
                sp.position = pos
                sp.velocity = CGVector(dx: CGFloat.rand(-260, 260) * Layout.scale, dy: CGFloat.rand(-100, 300) * Layout.scale)
                self.addPickup(sp)
            }
            let chest = Pickup(kind: .chest, tint: Palette.sun)
            chest.position = pos
            self.addPickup(chest)
            if self.hearts < self.maxHearts {
                let h = Pickup(kind: .heart, tint: Palette.berry)
                h.position = pos + CGPoint(x: 50 * Layout.scale, y: 0)
                self.addPickup(h)
            }
            self.nextWorld()
        }
    }

    private func nextWorld() {
        director.bossDefeated()
        Save.shared.bestWorldStep = director.step
        let w = director.world
        background.setWorld(w, animated: true)
        hud.setWorld(w, loop: director.loop)
        let number = Story.chapterNumber(forStep: director.step)
        if Save.shared.chaptersUnlocked < number {
            run(.sequence([.wait(forDuration: 2.2), .run { [weak self] in
                guard let self = self, self.state == .playing else { return }
                self.target = nil
                self.activeTouch = nil
                self.showChapters([Story.chapter(number)]) { [weak self] in self?.startPlaying() }
            }]))
        } else {
            run(.sequence([.wait(forDuration: 2), .run { [weak self] in
                self?.banner(w.name.uppercased(), sub: w.tagline, emoji: w.emoji, color: w.accent)
            }]))
        }
    }

    // MARK: - Конец забега и воскрешение

    private var reviveCost: Int { 150 * (revives + 1) }

    private func outOfHearts() {
        if freeRevive {
            freeRevive = false
            revive(paid: false)
            if let c = companion { banner("\(c.name) тебя спас!", sub: "Бесплатное воскрешение", emoji: c.emoji, color: Palette.mint) }
            return
        }
        state = .reviveOffer
        target = nil
        activeTouch = nil
        lumi.setMood(.sleepy)
        worldLayer.isPaused = true
        if revives < 2 && Save.shared.lights + runSparks >= reviveCost {
            showReviveOffer()
        } else {
            finishRun()
        }
    }

    private func revive(paid: Bool) {
        if paid {
            var cost = reviveCost
            let fromRun = min(runSparks, cost)
            runSparks -= fromRun
            cost -= fromRun
            Save.shared.lights -= cost
            revives += 1
        }
        hearts = max(2, maxHearts / 2)
        hud.setHearts(hearts, max: maxHearts)
        invulnTimer = 3
        lumi.wakeUp()
        worldLayer.isPaused = false
        for b in bullets where !b.isPlayer { b.dead = true; b.removeFromParent() }
        for e in enemies where !e.isGone && e.position.distance(to: lumi.position) < 220 * Layout.scale { e.vanish() }
        worldLayer.addChild(FX.ring(at: lumi.position, color: Palette.mint, radius: 220 * Layout.scale))
        worldLayer.addChild(FX.hearts(at: lumi.position))
        state = .playing
        lastTime = 0
        Haptics.success()
    }

    private func showReviveOffer() {
        let s = Layout.scale
        let node = SKNode()
        node.zPosition = Z.overlay
        let dim = SKSpriteNode(color: Palette.overlay, size: size)
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(dim)
        let width = Layout.contentWidth(size, max: 380)
        let panel = Panel(size: CGSize(width: width, height: 320 * s), color: Palette.panel, stroke: Palette.berry)
        panel.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(panel)

        let title = SKLabelNode.make("ЕЩЁ НЕ КОНЕЦ!", size: 28 * s, color: Palette.berry, font: Fonts.title)
        title.position = CGPoint(x: 0, y: 115 * s)
        panel.addChild(title)
        let sub = SKLabelNode.make("Бип может тебя перезапустить", size: 15 * s, color: Palette.textSoft, font: Fonts.body)
        sub.position = CGPoint(x: 0, y: 82 * s)
        panel.addChild(sub)

        let timerLabel = SKLabelNode.make("5", size: 40 * s, color: Palette.text, font: Fonts.title)
        timerLabel.position = CGPoint(x: 0, y: 35 * s)
        panel.addChild(timerLabel)

        let yes = Button("Воскреснуть ✨\(reviveCost)", icon: "❤️", width: 280, height: 60, color: Palette.mint, fontSize: 19) { [weak self] in
            self?.overlay?.removeFromParent()
            self?.overlay = nil
            self?.revive(paid: true)
        }
        yes.position = CGPoint(x: 0, y: -40 * s)
        yes.wiggleForever()
        panel.addChild(yes)

        let no = Button("Финиш", width: 180, height: 46, color: Palette.grey, fontSize: 17) { [weak self] in
            self?.overlay?.removeFromParent()
            self?.overlay = nil
            self?.finishRun()
        }
        no.position = CGPoint(x: 0, y: -115 * s)
        panel.addChild(no)

        var left = 5
        node.run(.repeat(.sequence([.wait(forDuration: 1), .run { [weak self] in
            left -= 1
            timerLabel.text = "\(max(0, left))"
            if left <= 0, let self = self, self.state == .reviveOffer {
                self.overlay?.removeFromParent()
                self.overlay = nil
                self.finishRun()
            }
        }]), count: 5))
        panel.popIn()
        addChild(node)
        overlay = node
    }

    private func finishRun() {
        guard state != .over else { return }
        state = .over
        target = nil
        activeTouch = nil
        lumi.setMood(.sleepy)
        worldLayer.isPaused = false
        if darkness != nil { endNight() }
        worldLayer.addChild(FX.burst(at: lumi.position, color: lumi.mainColor, count: 60, power: 1.5))

        let result = Save.RunResult(score: score, distance: Int(meters), sparks: runSparks, kills: kills,
                                    bosses: bossesBeaten, bestCombo: bestCombo, worldStep: director.step,
                                    powers: powersUsed, events: eventsCount, dashes: dashes,
                                    nearMisses: nearMisses, ults: ults, crew: crewThisRun)
        let (isRecord, missions) = Save.shared.record(result)
        let badges = Badges.check()
        run(.sequence([.wait(forDuration: 1.2), .run { [weak self] in
            self?.showResults(result, isRecord: isRecord, missions: missions, badges: badges)
        }]))
    }

    private func showResults(_ r: Save.RunResult, isRecord: Bool, missions: [Mission], badges: [Badge]) {
        let s = Layout.scale
        let node = SKNode()
        node.zPosition = Z.overlay
        let dim = SKSpriteNode(color: Palette.overlay, size: size)
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(dim)

        let extra = CGFloat(min(missions.count + badges.count, 4)) * 28
        let width = Layout.contentWidth(size, max: 440)
        let height = min(size.height * 0.9, (560 + extra) * s)
        let panel = Panel(size: CGSize(width: width, height: height), color: Palette.panel, stroke: Palette.lavender, radius: 30)
        panel.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(panel)

        var y = height / 2 - 42 * s
        let title = SKLabelNode.paragraph(Story.gameOverLines.randomElement() ?? "", size: 18 * s, width: width - 40 * s,
                                          color: Palette.textSoft, font: Fonts.bold)
        title.position = CGPoint(x: 0, y: y)
        panel.addChild(title)
        y -= 50 * s

        let scoreLabel = SKLabelNode.make("0", size: 52 * s, color: Palette.sun, font: Fonts.title)
        scoreLabel.position = CGPoint(x: 0, y: y)
        panel.addChild(scoreLabel)
        let finalScore = r.score
        scoreLabel.run(.customAction(withDuration: 1.0) { node, t in
            (node as? SKLabelNode)?.text = "\(Int(CGFloat(finalScore) * min(1, t / 1.0)))"
        })
        y -= 38 * s

        let recLabel = SKLabelNode.make(isRecord ? "🏆 НОВЫЙ РЕКОРД! 🏆" : "Рекорд: \(Save.shared.bestScore)",
                                        size: (isRecord ? 18 : 14) * s, color: isRecord ? Palette.berry : Palette.textSoft, font: Fonts.title)
        recLabel.position = CGPoint(x: 0, y: y)
        if isRecord {
            recLabel.run(.repeatForever(.sequence([.scale(to: 1.1, duration: 0.3), .scale(to: 1, duration: 0.3)])))
            node.run(.sequence([.wait(forDuration: 1), .run { [weak self] in
                guard let self = self else { return }
                self.addChild(FX.confetti(at: CGPoint(x: self.size.width / 2, y: self.size.height * 0.75), count: 100))
            }]))
        }
        panel.addChild(recLabel)
        y -= 40 * s

        let w = Worlds.world(forStep: r.worldStep)
        let stats = [
            "✨ Искр: \(r.sparks)      🎯 Врагов: \(r.kills)",
            "🔥 Лучшее комбо: \(r.bestCombo)      👹 Боссов: \(r.bosses)",
            "📏 \(r.distance) м      \(w.emoji) \(w.name)",
            "😱 Впритык: \(r.nearMisses)      💨 Рывков: \(r.dashes)"
        ]
        for line in stats {
            let l = SKLabelNode.make(line, size: 14 * s, color: Palette.text, font: Fonts.body)
            l.position = CGPoint(x: 0, y: y)
            panel.addChild(l)
            y -= 25 * s
        }
        y -= 6 * s
        for m in missions.prefix(3) {
            let l = SKLabelNode.make("📋 Задание: \(m.text)  +\(m.reward) ✨", size: 13 * s, color: Palette.mint, font: Fonts.bold)
            l.position = CGPoint(x: 0, y: y)
            panel.addChild(l)
            y -= 26 * s
        }
        for b in badges.prefix(2) {
            let l = SKLabelNode.make("\(b.emoji) Значок: \(b.title)  +\(b.reward) ✨", size: 13 * s, color: Palette.sun, font: Fonts.bold)
            l.position = CGPoint(x: 0, y: y)
            panel.addChild(l)
            y -= 26 * s
        }

        let again = Button("РЕВАНШ!", icon: "⚔️", width: 260, height: 62, color: Palette.berry, fontSize: 22) { [weak self] in
            guard let self = self else { return }
            SceneRouter.go(to: GameScene(size: self.size, startStep: self.startStep), from: self)
        }
        again.position = CGPoint(x: 0, y: -height / 2 + 160 * s)
        again.wiggleForever()
        panel.addChild(again)

        let upgrade = Button("Прокачка", icon: "🔧", width: 200, height: 48, color: Palette.sun, fontSize: 17) { [weak self] in
            guard let self = self else { return }
            SceneRouter.go(to: WorkshopScene(size: self.size), from: self)
        }
        upgrade.position = CGPoint(x: 0, y: -height / 2 + 96 * s)
        panel.addChild(upgrade)

        let home = Button("Меню", icon: "🏠", width: 200, height: 46, color: Palette.lavender, fontSize: 17) { [weak self] in
            guard let self = self else { return }
            SceneRouter.go(to: MenuScene(size: self.size), from: self)
        }
        home.position = CGPoint(x: 0, y: -height / 2 + 40 * s)
        panel.addChild(home)

        panel.popIn()
        addChild(node)
        overlay = node
    }

    // MARK: - Пауза

    private func togglePause() {
        switch state {
        case .playing:
            state = .paused
            worldLayer.isPaused = true
            activeTouch = nil
            target = nil
            showPause()
        case .paused:
            state = .playing
            worldLayer.isPaused = false
            overlay?.removeFromParent()
            overlay = nil
            lastTime = 0
        default:
            break
        }
    }

    private func showPause() {
        let s = Layout.scale
        let node = SKNode()
        node.zPosition = Z.overlay
        let dim = SKSpriteNode(color: Palette.overlay, size: size)
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(dim)
        let width = Layout.contentWidth(size, max: 380)
        let panel = Panel(size: CGSize(width: width, height: 330 * s), color: Palette.panel, stroke: Palette.lavender)
        panel.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(panel)

        let title = SKLabelNode.make("ПАУЗА", size: 34 * s, color: Palette.text, font: Fonts.title)
        title.position = CGPoint(x: 0, y: 115 * s)
        panel.addChild(title)
        let info = SKLabelNode.make("Очки: \(score)  ·  ✨ \(runSparks)  ·  🎯 \(kills)", size: 15 * s,
                                    color: Palette.textSoft, font: Fonts.body)
        info.position = CGPoint(x: 0, y: 78 * s)
        panel.addChild(info)

        let resume = Button("Продолжить", icon: "▶️", width: 250, height: 60, color: Palette.mint, fontSize: 20) { [weak self] in
            self?.togglePause()
        }
        resume.position = CGPoint(x: 0, y: 15 * s)
        panel.addChild(resume)

        let quit = Button("Сдаться", icon: "🏳️", width: 250, height: 54, color: Palette.grey, fontSize: 18) { [weak self] in
            guard let self = self else { return }
            self.overlay?.removeFromParent()
            self.overlay = nil
            self.state = .playing
            self.worldLayer.isPaused = false
            self.finishRun()
        }
        quit.position = CGPoint(x: 0, y: -60 * s)
        panel.addChild(quit)

        let note = SKLabelNode.make("Искры и прогресс заданий сохранятся", size: 12 * s, color: Palette.textSoft, font: Fonts.body)
        note.position = CGPoint(x: 0, y: -125 * s)
        panel.addChild(note)

        panel.popIn()
        addChild(node)
        overlay = node
    }

    // MARK: - HUD и тряска

    private func refreshHUD() {
        hud.setScore(score)
        hud.setSparks(runSparks)
        hud.setDistance(Int(meters))
        hud.setCombo(combo, multiplier: multiplier, fraction: CGFloat(comboTimer / comboWindow))
        hud.setProgress(director.progress)
        hud.ultButton.setCharge(ultCharge)
        hud.setDashReady(dashCooldown <= 0, fraction: CGFloat(1 - dashCooldown / dashCooldownMax))
        var parts: [String] = []
        if tripleTimer > 0 { parts.append("🔱\(Int(ceil(tripleTimer)))") }
        if laserTimer > 0 { parts.append("⚡\(Int(ceil(laserTimer)))") }
        if magnetTimer > 0 { parts.append("🧲\(Int(ceil(magnetTimer)))") }
        if slowTimer > 0.7 { parts.append("⏳\(Int(ceil(slowTimer)))") }
        if rocketTimer > 0 { parts.append("🚀\(Int(ceil(rocketTimer)))") }
        if turboTimer > 0 { parts.append("×2 \(Int(ceil(turboTimer)))") }
        if goldRushTimer > 0 { parts.append("💰\(Int(ceil(goldRushTimer)))") }
        if hasShield { parts.append("🛡") }
        hud.setPowers(parts.joined(separator: "  "))
    }

    private func addShake(_ amount: CGFloat) {
        shake = max(shake, amount * Layout.scale)
    }

    private func updateShake(dt: TimeInterval) {
        if shake > 0.2 {
            worldLayer.position = CGPoint(x: CGFloat.rand(-shake, shake), y: CGFloat.rand(-shake, shake))
            shake = max(0, shake - CGFloat(dt) * 60)
        } else if worldLayer.position != .zero {
            worldLayer.position = .zero
        }
    }

    // MARK: - Касания

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let p = touch.location(in: self)
        if let st = story {
            st.handleTap(at: p, in: self)
            return
        }
        if let o = overlay {
            pressButton(at: p, inside: o)
            return
        }
        if hud.ultButton.contains(scenePoint: p) {
            hud.ultButton.trigger()
            return
        }
        if pressButton(at: p) { return }
        guard state == .playing, activeTouch == nil else { return }
        activeTouch = touch
        touchOffset = lumi.position - p
        target = lumi.position
        lastTouchPoint = p
        lastTouchTime = touch.timestamp
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard state == .playing, let t = activeTouch, touches.contains(t) else { return }
        let p = t.location(in: self)
        let dtTouch = max(0.001, t.timestamp - lastTouchTime)
        let delta = p - lastTouchPoint
        let speed = delta.length / CGFloat(dtTouch)
        lastTouchPoint = p
        lastTouchTime = t.timestamp
        if speed > 2600 * Layout.scale && delta.length > 18 * Layout.scale && dashCooldown <= 0 {
            tryDash(direction: delta)
            return
        }
        if dashTimer <= 0 {
            target = p + touchOffset
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = activeTouch, touches.contains(t) { activeTouch = nil }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = activeTouch, touches.contains(t) { activeTouch = nil }
    }
}
