//
//  GameScene.swift
//  Полёт Люми: управление одним пальцем, огоньки, друзья, подарки, сюрпризы,
//  встречи с Серой Дрёмой и бесконечная смена миров.
//

import SpriteKit
import UIKit

final class GameScene: SKScene {
    private enum State { case story, playing, paused, over }

    // MARK: Узлы

    private var state: State = .story
    private let worldLayer = SKNode()
    private var background: WorldBackground!
    private let lumi = Lumi()
    private let trail = FriendTrail()
    private var hud: GameHUD!
    private var director: Director!
    private var drema: Drema?
    private var darkness: SKSpriteNode?
    private var overlay: SKNode?
    private var story: StoryOverlay?

    private var pickups: [Pickup] = []
    private var hazards: [Hazard] = []
    private var specials: [Thing] = []

    // MARK: Состояние полёта

    private let startStep: Int
    private var lastTime: TimeInterval = 0
    private var light: CGFloat = 1
    private var meters: CGFloat = 0
    private var runLights = 0
    private var runFriends: [Friend] = []
    private var keysCollected = 0
    private var dremasThisRun = 0
    private var powersThisRun = 0
    private var eventsThisRun = 0
    private var invulnTimer: TimeInterval = 0
    private var magnetTimer: TimeInterval = 0
    private var rocketTimer: TimeInterval = 0
    private var doubleTimer: TimeInterval = 0
    private var rainbowTimer: TimeInterval = 0
    private var hasShield = false
    private var wind: CGFloat = 0
    private var windTimer: TimeInterval = 0
    private var activeEvent: EventKind?
    private var eventTime: TimeInterval = 0
    private var eventTick: TimeInterval = 0
    private var nightTimer: TimeInterval = 0
    private var wakesLeft = 0
    private var companion: Friend?
    private var perk: Perk? { companion?.perk }
    private var tilt: CGFloat = 0

    // MARK: Управление

    private var activeTouch: UITouch?
    private var touchOffset: CGPoint = .zero
    private var target: CGPoint?

    private var bounds: CGRect { CGRect(origin: .zero, size: size) }
    private var insets: UIEdgeInsets { SafeArea.insets(view) }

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
        director = Director(startStep: startStep, perk: companion?.perk)

        background = WorldBackground(size: size, world: director.world)
        addChild(background)
        addChild(worldLayer)

        trail.zPosition = Z.companions
        worldLayer.addChild(trail)
        if let c = companion { trail.setFriends([c.emoji]) }

        lumi.position = CGPoint(x: size.width / 2, y: size.height * 0.26)
        worldLayer.addChild(lumi)
        lumi.applyCurrentLook(trailTarget: worldLayer)

        hud = GameHUD(onPause: { [weak self] in self?.togglePause() })
        addChild(hud)
        hud.layout(size: size, insets: insets)
        hud.setWorld(director.world, dream: director.dream)
        hud.setLight(light)
        hud.setFriends(0)
        hud.setLights(0)

        applyStartPerks()

        NotificationCenter.default.addObserver(self, selector: #selector(themeChanged),
                                               name: Theme.didChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(appWillResign),
                                               name: UIApplication.willResignActiveNotification, object: nil)

        beginWithStory()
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

    private func applyStartPerks() {
        wakesLeft = companion == nil ? 0 : (perk == .secondWind ? 2 : 1)
        if perk == .startShield { setShield(true) }
        if perk == .bigStart { rocketTimer = 3 }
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
        let isLast = rest.isEmpty
        let overlayNode = StoryOverlay(chapter: first, size: size, finalButton: isLast ? "Полетели! 🚀" : "Дальше ▶") { [weak self] in
            self?.story = nil
            if first.number == 0 { Save.shared.prologueSeen = true }
            self?.showChapters(rest, completion: completion)
        }
        addChild(overlayNode)
        story = overlayNode
    }

    private func startPlaying() {
        state = .playing
        lastTime = 0
        let w = director.world
        addChild(Popups.banner(w.name, subtitle: w.tagline, emoji: w.emoji, in: size, color: w.accent))
        if let c = companion {
            run(.sequence([.wait(forDuration: 2.4), .run { [weak self] in
                guard let self = self else { return }
                self.addChild(Popups.banner("\(c.name) с тобой!", subtitle: c.perk.text, emoji: c.emoji,
                                            in: self.size, color: Palette.mint))
            }]))
        }
    }

    // MARK: - Игровой цикл

    override func update(_ currentTime: TimeInterval) {
        let dt: TimeInterval = lastTime == 0 ? 1.0 / 60.0 : min(currentTime - lastTime, 1.0 / 30.0)
        lastTime = currentTime

        switch state {
        case .playing:
            step(dt: dt)
        case .over:
            lumi.update(dt: dt, tilt: 0, rainbowMode: false)
            background.update(dt: dt, scroll: CGFloat(dt) * 30 * Layout.scale)
        case .story, .paused:
            break
        }
    }

    private func step(dt: TimeInterval) {
        let d = CGFloat(dt)
        let s = Layout.scale

        // Таймеры
        invulnTimer = max(0, invulnTimer - dt)
        magnetTimer = max(0, magnetTimer - dt)
        rocketTimer = max(0, rocketTimer - dt)
        doubleTimer = max(0, doubleTimer - dt)
        rainbowTimer = max(0, rainbowTimer - dt)
        windTimer = max(0, windTimer - dt)
        if windTimer <= 0 { wind = wind.lerp(to: 0, 0.05) }

        // Скорость и прокрутка
        let rocketBoost: CGFloat = rocketTimer > 0 ? 2.3 : 1
        let speed = 200 * s * director.speedMultiplier * rocketBoost
        let scroll = speed * d
        meters += scroll / (10 * s)

        // Свет постепенно тратится
        if drema == nil || drema?.hasArrived == true {
            let drain: CGFloat = perk == .slowDrain ? 0.024 : 0.034
            if rocketTimer <= 0 && rainbowTimer <= 0 { light -= drain * d }
        }
        light = light.clamped(0, 1)
        lumi.setGlowStrength(light)

        // Движение Люми
        moveLumi(dt: dt)

        // Мир и сказочник
        background.update(dt: dt, scroll: scroll)
        let out = director.update(dt: dt, meters: scroll / (10 * s), bounds: bounds,
                                  eventsAllowed: activeEvent == nil && drema == nil)
        for p in out.pickups { add(p) }
        for h in out.hazards { add(h) }
        if let e = out.event { startEvent(e) }
        if out.startDrema { startDrema() }

        updateEvent(dt: dt)
        updateDrema(dt: dt)

        // Объекты
        let magnetBase: CGFloat = perk == .magnet ? 110 : 45
        let magnetRadius = (magnetTimer > 0 || rocketTimer > 0 ? 220 : magnetBase) * s
        let ctx = ThingContext(lumiPosition: lumi.position, bounds: bounds, magnetRadius: magnetRadius, wind: wind)
        for p in pickups where !p.isGone {
            p.update(dt: dt, scroll: scroll, ctx: ctx)
            if p.isOutside(bounds) {
                if case .key = p.kind { director.keyMissed() }
                p.vanish(pop: false)
            }
        }
        for h in hazards where !h.isGone {
            h.update(dt: dt, scroll: scroll, ctx: ctx)
            if h.isOutside(bounds) { h.vanish(pop: false) }
        }
        for t in specials where !t.isGone {
            t.update(dt: dt, scroll: scroll, ctx: ctx)
            if t.isOutside(bounds) { t.vanish(pop: false) }
        }

        collide()

        pickups.removeAll { $0.isGone }
        hazards.removeAll { $0.isGone }
        specials.removeAll { $0.isGone }

        trail.update(lumiPosition: lumi.position, scroll: scroll)
        lumi.update(dt: dt, tilt: tilt, rainbowMode: rainbowTimer > 0 || rocketTimer > 0)
        lumi.setShield(hasShield)

        refreshHUD()

        if light <= 0 { lightRanOut() }
    }

    private func moveLumi(dt: TimeInterval) {
        let s = Layout.scale
        let minX = bounds.minX + 24 * s
        let maxX = bounds.maxX - 24 * s
        let minY = bounds.minY + max(insets.bottom, 10) + 60 * s
        let maxY = bounds.maxY * 0.62
        var pos = lumi.position
        let oldX = pos.x
        if let t = target {
            let f = CGFloat(min(1, dt * 12))
            pos.x = pos.x.lerp(to: t.x, f)
            pos.y = pos.y.lerp(to: t.y, f)
        }
        pos.x += wind * CGFloat(dt) * 0.55
        pos.x = pos.x.clamped(minX, maxX)
        pos.y = pos.y.clamped(minY, maxY)
        lumi.position = pos
        let vx = (pos.x - oldX) / CGFloat(max(dt, 0.001))
        tilt = (-vx / (1400 * s)).clamped(-0.4, 0.4)
        if let t = target {
            target = CGPoint(x: t.x.clamped(minX, maxX), y: t.y.clamped(minY, maxY))
        }
    }

    private func add(_ thing: Thing) {
        worldLayer.addChild(thing)
        if let p = thing as? Pickup {
            pickups.append(p)
        } else if let h = thing as? Hazard {
            hazards.append(h)
        } else {
            specials.append(thing)
        }
    }

    // MARK: - Столкновения

    private var invulnerable: Bool { invulnTimer > 0 || rocketTimer > 0 || rainbowTimer > 0 }

    private func collide() {
        let lp = lumi.position
        let lr = lumi.radius

        for p in pickups where !p.isGone {
            if p.position.distance(to: lp) < p.radius + lr {
                collect(p)
            }
        }

        for h in hazards where !h.isGone {
            if h.hits(lp, radius: lr * 0.8) {
                bump(into: h)
            }
        }

        if let d = drema, d.hasArrived, !d.isLaughing, invulnTimer <= 0 {
            if d.position.distance(to: lp) < d.radius * 0.75 + lr {
                // Дрёма не обижает: мягко отталкивает Люми вниз
                lumi.position.y -= 40 * Layout.scale
                target = lumi.position
                lumi.flashMood(.wow)
                invulnTimer = 0.6
                Haptics.light()
            }
        }

        for t in specials where !t.isGone {
            if let whale = t as? Whale, !whale.gaveRide, whale.position.distance(to: lp) < 70 * Layout.scale {
                whale.giveRide()
                activatePower(.rainbow, announce: false)
                worldLayer.addChild(Popups.floating("Ура, покатаемся!", at: lp + CGPoint(x: 0, y: 50 * Layout.scale),
                                                    color: Palette.sky, size: 20))
                for i in 0..<10 {
                    let o = Pickup(kind: .orb(1), tint: Palette.sky)
                    o.position = whale.position + CGPoint(x: CGFloat(i - 5) * 26 * Layout.scale, y: 60 * Layout.scale)
                    add(o)
                }
            }
        }
    }

    private func collect(_ p: Pickup) {
        p.vanish()
        let pos = p.position
        switch p.kind {
        case .orb(let value):
            var amount = value
            if doubleTimer > 0 { amount *= 2 }
            if perk == .luckyFinder && Double.chance(0.15) { amount += 1 }
            runLights += amount
            light += 0.035 * CGFloat(value)
            if Int.random(in: 0..<3) == 0 {
                worldLayer.addChild(FX.burst(at: pos, color: director.world.accent, count: 6, power: 0.5))
            }
            if amount > 1 {
                worldLayer.addChild(Popups.floating("+\(amount)", at: pos, color: Palette.sun, size: 16))
            }
            lumi.bounce()

        case .bigOrb:
            let amount = doubleTimer > 0 ? 30 : 15
            runLights += amount
            light += 0.35
            worldLayer.addChild(FX.burst(at: pos, color: Palette.sun, count: 40, power: 1.4))
            worldLayer.addChild(FX.ring(at: pos, color: Palette.sun, radius: 120 * Layout.scale))
            worldLayer.addChild(Popups.floating("+\(amount) ✨", at: pos, color: Palette.sun, size: 24))
            lumi.flashMood(.wow)
            Haptics.success()

        case .key:
            keysCollected += 1
            hud.setKeys(keysCollected)
            worldLayer.addChild(FX.burst(at: pos, color: SKColor(hex: 0xFFE066), count: 30, power: 1.2))
            worldLayer.addChild(Popups.floating("Ключик \(keysCollected)/3!", at: pos, color: Palette.sun, size: 20))
            lumi.flashMood(.wow)
            Haptics.success()
            drema?.giggle(progress: keysCollected)
            if keysCollected >= 3 { befriendDrema() }

        case .power(let kind):
            activatePower(kind, announce: true)

        case .friend(let f):
            rescue(f, at: pos)

        case .gift:
            openGift(at: pos)
        }
        light = light.clamped(0, 1)
    }

    private func bump(into h: Hazard) {
        if rainbowTimer > 0 || rocketTimer > 0 {
            h.calmDown()
            worldLayer.addChild(FX.burst(at: h.position, color: Palette.pink, count: 16))
            let o = Pickup(kind: .orb(2), tint: Palette.pink)
            o.position = h.position
            add(o)
            return
        }
        guard invulnTimer <= 0 else { return }
        h.calmDown()
        if hasShield {
            setShield(false)
            invulnTimer = 0.8
            worldLayer.addChild(FX.ring(at: lumi.position, color: Palette.sky, radius: 90 * Layout.scale))
            worldLayer.addChild(Popups.floating("Пузырь спас!", at: lumi.position + CGPoint(x: 0, y: 40 * Layout.scale),
                                                color: Palette.sky, size: 18))
            Haptics.light()
            return
        }
        let loss: CGFloat = perk == .softHits ? 0.1 : 0.2
        light -= loss
        invulnTimer = 1.3
        lumi.flashMood(.ouch, for: 0.9)
        lumi.wobble()
        worldLayer.addChild(FX.burst(at: lumi.position, color: Palette.grey, count: 14, power: 0.7))
        worldLayer.addChild(Popups.floating(["Ой!", "Апчхи!", "Ух!", "Зевок…"].randomElement() ?? "Ой!",
                                            at: lumi.position + CGPoint(x: 0, y: 40 * Layout.scale),
                                            color: Palette.grey, size: 18))
        Haptics.bump()
        lumi.run(.sequence([.repeat(.sequence([.fadeAlpha(to: 0.4, duration: 0.1), .fadeAlpha(to: 1, duration: 0.1)]), count: 6)]))
    }

    private func setShield(_ on: Bool) {
        hasShield = on
        lumi.setShield(on)
    }

    // MARK: - Подарки и друзья

    private func activatePower(_ kind: PowerKind, announce: Bool) {
        powersThisRun += 1
        let bonus: TimeInterval = perk == .longPowers ? 1.5 : 1
        switch kind {
        case .magnet: magnetTimer = kind.duration * bonus
        case .shield: setShield(true)
        case .rocket: rocketTimer = kind.duration * bonus
        case .double: doubleTimer = kind.duration * bonus
        case .rainbow: rainbowTimer = kind.duration * bonus
        }
        worldLayer.addChild(FX.ring(at: lumi.position, color: kind.color, radius: 80 * Layout.scale))
        worldLayer.addChild(FX.burst(at: lumi.position, color: kind.color, count: 20))
        if announce {
            worldLayer.addChild(Popups.floating("\(kind.emoji) \(kind.title)", at: lumi.position + CGPoint(x: 0, y: 50 * Layout.scale),
                                                color: kind.color, size: 20))
        }
        lumi.flashMood(.wow)
        Haptics.light()
    }

    private func rescue(_ f: Friend, at pos: CGPoint) {
        let isNew = Save.shared.rescue(f)
        runFriends.append(f)
        trail.addFriend(f.emoji, from: pos)
        trail.cheer()
        worldLayer.addChild(FX.hearts(at: pos))
        worldLayer.addChild(FX.burst(at: pos, color: Palette.pink, count: 24))
        runLights += isNew ? 20 : 8
        light += 0.2
        lumi.flashMood(.wow, for: 1)
        Haptics.success()
        if isNew {
            addChild(Popups.banner("\(f.name) спасён!", subtitle: f.thanks, emoji: f.emoji, in: size, color: Palette.pink))
            if companion == nil {
                companion = f
                wakesLeft = f.perk == .secondWind ? 2 : 1
            }
        } else {
            worldLayer.addChild(Popups.floating("\(f.emoji) Привет снова!", at: pos, color: Palette.pink, size: 18))
        }
    }

    private func openGift(at pos: CGPoint) {
        worldLayer.addChild(FX.confetti(at: pos, count: 40))
        if Bool.random() {
            let amount = 25
            runLights += amount
            worldLayer.addChild(Popups.floating("+\(amount) ✨", at: pos, color: Palette.sun, size: 24))
        } else {
            activatePower(PowerKind.allCases.randomElement() ?? .rainbow, announce: true)
        }
        Haptics.success()
    }

    // MARK: - Неожиданные события

    private func startEvent(_ e: EventKind) {
        activeEvent = e
        eventTime = e.duration
        eventTick = 0
        eventsThisRun += 1
        let s = Layout.scale
        addChild(Popups.banner(e.title, subtitle: nil, emoji: e.emoji, in: size, color: director.world.accent))
        Haptics.light()

        switch e {
        case .windGust:
            wind = (Bool.random() ? 1 : -1) * 170 * s
            windTimer = e.duration
            let streaks = SKEmitterNode()
            streaks.particleTexture = TextureFactory.softDot
            streaks.particleBirthRate = 30
            streaks.particleLifetime = 1.2
            streaks.particleSpeed = abs(wind) * 3
            streaks.emissionAngle = wind > 0 ? 0 : .pi
            streaks.particlePositionRange = CGVector(dx: 0, dy: size.height)
            streaks.position = CGPoint(x: wind > 0 ? -20 : size.width + 20, y: size.height / 2)
            streaks.particleScaleX = 3
            streaks.particleScale = 0.3 * s
            streaks.particleAlpha = 0.5
            streaks.particleColor = .white
            streaks.particleColorBlendFactor = 1
            streaks.zPosition = Z.effects
            streaks.run(.sequence([.wait(forDuration: e.duration), .run { streaks.particleBirthRate = 0 },
                                   .wait(forDuration: 1.5), .removeFromParent()]))
            addChild(streaks)
        case .rainbowBridge:
            let colors = Palette.rainbow
            for i in 0..<18 {
                let t = CGFloat(i) / 17
                let x = bounds.minX + 40 * s + t * (bounds.width - 80 * s)
                let y = bounds.maxY + 60 * s + sin(t * .pi) * 160 * s
                let o = Pickup(kind: .orb(2), tint: colors[i % colors.count])
                o.position = CGPoint(x: x, y: y)
                add(o)
            }
        case .whale:
            let w = Whale(fromLeft: Bool.random(), y: bounds.maxY * 0.55, bounds: bounds)
            add(w)
        case .nightfall:
            startNight()
        case .giftBox:
            let g = Pickup(kind: .gift, tint: Palette.pink)
            g.position = CGPoint(x: bounds.midX, y: bounds.maxY + 50 * s)
            add(g)
        case .friendParade:
            let fromLeft = Bool.random()
            let pool = Friends.all.map { $0.emoji }
            for i in 0..<6 {
                let p = Parader(emoji: pool.randomElement() ?? "🐰", fromLeft: fromLeft,
                                y: bounds.maxY * CGFloat.rand(0.45, 0.85), bounds: bounds)
                p.position.x += (fromLeft ? -1 : 1) * CGFloat(i) * 60 * s
                add(p)
            }
            for i in 0..<8 {
                let o = Pickup(kind: .orb(1), tint: Palette.pink)
                o.position = CGPoint(x: bounds.minX + bounds.width * CGFloat(i + 1) / 9, y: bounds.maxY + 40 * s)
                add(o)
            }
        case .bigOrb:
            let b = Pickup(kind: .bigOrb, tint: Palette.sun)
            b.position = CGPoint(x: CGFloat.rand(bounds.minX + 80 * s, bounds.maxX - 80 * s), y: bounds.maxY + 60 * s)
            add(b)
        case .starfall, .sleepyRain:
            break
        }
    }

    private func updateEvent(dt: TimeInterval) {
        guard let e = activeEvent else { return }
        eventTime -= dt
        eventTick += dt
        let s = Layout.scale
        switch e {
        case .starfall:
            if eventTick > 0.13 {
                eventTick = 0
                let o = Pickup(kind: .orb(1), tint: Palette.rainbow.randomElement() ?? Palette.sun)
                o.position = CGPoint(x: CGFloat.rand(bounds.minX + 30 * s, bounds.maxX - 30 * s), y: bounds.maxY + 20 * s)
                o.velocity = CGVector(dx: CGFloat.rand(-40, 40) * s, dy: -160 * s)
                add(o)
            }
        case .sleepyRain:
            if eventTick > 0.4 {
                eventTick = 0
                let drop = Hazard(kind: .drop, tint: director.world.accent)
                drop.position = CGPoint(x: CGFloat.rand(bounds.minX + 30 * s, bounds.maxX - 30 * s), y: bounds.maxY + 20 * s)
                drop.velocity = CGVector(dx: 0, dy: -150 * s)
                add(drop)
            }
        default:
            break
        }
        if nightTimer > 0 {
            nightTimer -= dt
            darkness?.position = lumi.position
            if nightTimer <= 0 { endNight() }
        }
        if eventTime <= 0 && nightTimer <= 0 {
            activeEvent = nil
        }
    }

    private func startNight() {
        nightTimer = EventKind.nightfall.duration
        let side = max(size.width, size.height) * 3.2
        let dark = SKSpriteNode(texture: TextureFactory.spotlight, size: CGSize(width: side, height: side))
        dark.zPosition = Z.darkness
        dark.position = lumi.position
        dark.alpha = 0
        dark.setScale(perk == .nightVision ? 1.5 : 1)
        dark.run(.fadeAlpha(to: Theme.isDark ? 0.95 : 0.85, duration: 0.8))
        worldLayer.addChild(dark)
        darkness = dark
        for _ in 0..<12 {
            let o = Pickup(kind: .orb(2), tint: Palette.sun)
            o.position = CGPoint(x: CGFloat.rand(bounds.minX + 40, bounds.maxX - 40),
                                 y: CGFloat.rand(bounds.maxY, bounds.maxY * 1.8))
            add(o)
        }
    }

    private func endNight() {
        darkness?.run(.sequence([.fadeOut(withDuration: 0.8), .removeFromParent()]))
        darkness = nil
        nightTimer = 0
    }

    // MARK: - Серая Дрёма

    private func startDrema() {
        keysCollected = 0
        let playful = director.step >= Worlds.all.count
        let d = Drema(playful: playful)
        d.position = CGPoint(x: bounds.midX, y: bounds.maxY + 140 * Layout.scale)
        worldLayer.addChild(d)
        drema = d
        hud.showKeys(true)
        hud.setKeys(0)
        let lines = playful ? Story.dremaHides : Story.dremaAppears
        addChild(Popups.banner(lines.randomElement() ?? "", subtitle: "Собери 3 звёздных ключика", emoji: "☁️",
                               in: size, color: Palette.lavender))
        Haptics.warning()
        // Убираем тучки, чтобы встреча была честной и спокойной
        for h in hazards where !h.isGone && h.position.y > bounds.maxY * 0.5 { h.calmDown() }
        if activeEvent == .nightfall { endNight() }
    }

    private func updateDrema(dt: TimeInterval) {
        guard let d = drema else { return }
        d.update(dt: dt, bounds: bounds)
        guard d.hasArrived, !d.isLaughing else { return }

        if let key = director.updateDrema(dt: dt, bounds: bounds, keysCollected: keysCollected) {
            add(key)
        }

        d.dropTimer -= dt
        if d.dropTimer <= 0 {
            d.dropTimer = d.playful ? 2.6 : 2.0
            let drop = Hazard(kind: .drop, tint: director.world.accent)
            drop.position = d.position + CGPoint(x: CGFloat.rand(-60, 60) * Layout.scale, y: -40 * Layout.scale)
            drop.velocity = CGVector(dx: 0, dy: -110 * Layout.scale)
            drop.scrollFactor = 0.5
            add(drop)
        }
    }

    private func befriendDrema() {
        guard let d = drema else { return }
        dremasThisRun += 1
        hud.showKeys(false)
        light = min(1, light + 0.35)
        addChild(Popups.banner(Story.dremaLaughs.randomElement() ?? "Ха-ха!", subtitle: nil, emoji: "💖",
                               in: size, color: Palette.pink))
        worldLayer.addChild(FX.confetti(at: d.position, count: 90))
        for h in hazards where !h.isGone { h.calmDown() }
        Haptics.success()
        d.laughAndLeave { [weak self] in
            self?.drema = nil
            self?.nextWorld()
        }
    }

    private func nextWorld() {
        director.dremaBefriended()
        Save.shared.bestWorldStep = director.step
        let w = director.world
        background.setWorld(w, animated: true)
        hud.setWorld(w, dream: director.dream)

        // Радужный подарок за новый мир
        let s = Layout.scale
        for i in 0..<12 {
            let a = CGFloat(i) / 12 * 2 * .pi
            let o = Pickup(kind: .orb(2), tint: Palette.rainbow[i % Palette.rainbow.count])
            o.position = CGPoint(x: bounds.midX + cos(a) * 90 * s, y: bounds.maxY + 140 * s + sin(a) * 90 * s)
            add(o)
        }

        let number = Story.chapterNumber(forStep: director.step)
        if Save.shared.chaptersUnlocked < number {
            state = .story
            target = nil
            activeTouch = nil
            run(.sequence([.wait(forDuration: 0.6), .run { [weak self] in
                self?.showChapters([Story.chapter(number)]) { [weak self] in
                    self?.startPlaying()
                }
            }]))
        } else {
            addChild(Popups.banner(w.name, subtitle: w.tagline, emoji: w.emoji, in: size, color: w.accent))
        }
    }

    // MARK: - Конец полёта

    private func lightRanOut() {
        if wakesLeft > 0, let c = companion {
            wakesLeft -= 1
            light = 0.55
            invulnTimer = 2
            let line = String(format: Story.wakeLines.randomElement() ?? "%@", c.name)
            addChild(Popups.banner(line, subtitle: nil, emoji: c.emoji, in: size, color: Palette.mint))
            worldLayer.addChild(FX.ring(at: lumi.position, color: Palette.mint, radius: 160 * Layout.scale))
            worldLayer.addChild(FX.hearts(at: lumi.position))
            trail.cheer()
            Haptics.success()
            return
        }
        finishRun()
    }

    private func finishRun() {
        guard state == .playing else { return }
        state = .over
        target = nil
        activeTouch = nil
        lumi.setMood(.sleepy)
        lumi.run(.moveBy(x: 0, y: -30 * Layout.scale, duration: 1.2))
        let z = SKLabelNode.make("z z z", size: 22 * Layout.scale, color: Palette.text, font: Fonts.title)
        z.position = lumi.position + CGPoint(x: 30 * Layout.scale, y: 30 * Layout.scale)
        z.zPosition = Z.effects
        worldLayer.addChild(z)
        z.run(.repeatForever(.sequence([.moveBy(x: 4, y: 10, duration: 0.8), .moveBy(x: -4, y: -10, duration: 0.8)])))
        if darkness != nil { endNight() }

        let result = Save.RunResult(distance: Int(meters), lights: runLights, friends: runFriends,
                                    worldStep: director.step, dremas: dremasThisRun,
                                    powers: powersThisRun, events: eventsThisRun)
        let isRecord = Save.shared.record(result)
        let badges = Badges.check(lastRunDistance: Int(meters))
        run(.sequence([.wait(forDuration: 1.4), .run { [weak self] in
            self?.showResults(result, isRecord: isRecord, badges: badges)
        }]))
    }

    private func showResults(_ r: Save.RunResult, isRecord: Bool, badges: [Badge]) {
        let s = Layout.scale
        let node = SKNode()
        node.zPosition = Z.overlay
        let dim = SKSpriteNode(color: Palette.overlay, size: size)
        dim.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(dim)

        let width = Layout.contentWidth(size, max: 440)
        let height = min(size.height * 0.86, (520 + CGFloat(min(badges.count, 3)) * 34) * s)
        let panel = Panel(size: CGSize(width: width, height: height), color: Palette.panel, stroke: Palette.lavender, radius: 30)
        panel.position = CGPoint(x: size.width / 2, y: size.height / 2)
        node.addChild(panel)

        var y = height / 2 - 50 * s
        let moon = SKLabelNode.emoji("🌙💤", size: 46 * s)
        moon.position = CGPoint(x: 0, y: y)
        panel.addChild(moon)
        moon.run(.repeatForever(.sequence([.moveBy(x: 0, y: 6, duration: 0.9), .moveBy(x: 0, y: -6, duration: 0.9)])))
        y -= 50 * s

        let title = SKLabelNode.paragraph(Story.sleepyLines.randomElement() ?? "Люми уснул", size: 20 * s,
                                          width: width - 40 * s, color: Palette.text, font: Fonts.title)
        title.position = CGPoint(x: 0, y: y)
        panel.addChild(title)
        y -= 48 * s

        let distance = SKLabelNode.make("\(r.distance) м", size: 44 * s, color: Palette.sun, font: Fonts.title)
        distance.position = CGPoint(x: 0, y: y)
        panel.addChild(distance)
        y -= 34 * s

        if isRecord {
            let rec = SKLabelNode.make("⭐ Новый рекорд! ⭐", size: 18 * s, color: Palette.pink, font: Fonts.title)
            rec.position = CGPoint(x: 0, y: y)
            rec.run(.repeatForever(.sequence([.scale(to: 1.1, duration: 0.4), .scale(to: 1, duration: 0.4)])))
            panel.addChild(rec)
        } else {
            let best = SKLabelNode.make("Рекорд: \(Save.shared.bestDistance) м", size: 15 * s, color: Palette.textSoft, font: Fonts.body)
            best.position = CGPoint(x: 0, y: y)
            panel.addChild(best)
        }
        y -= 40 * s

        let w = Worlds.world(forStep: r.worldStep)
        let lines = [
            "✨ Огоньков: \(r.lights)",
            "🐾 Друзей спасено: \(r.friends.count)",
            "\(w.emoji) Дальше всего: \(w.name)",
            "😂 Дрёма смеялась: \(r.dremas)"
        ]
        for line in lines {
            let l = SKLabelNode.make(line, size: 16 * s, color: Palette.text, font: Fonts.body)
            l.position = CGPoint(x: 0, y: y)
            panel.addChild(l)
            y -= 26 * s
        }

        if !badges.isEmpty {
            y -= 8 * s
            for b in badges.prefix(3) {
                let l = SKLabelNode.make("\(b.emoji) Новый значок: \(b.title)  +\(b.reward)", size: 14 * s,
                                         color: Palette.mint, font: Fonts.bold)
                l.position = CGPoint(x: 0, y: y)
                panel.addChild(l)
                y -= 30 * s
            }
            node.run(.sequence([.wait(forDuration: 0.5), .run { [weak self] in
                guard let self = self else { return }
                self.addChild(FX.confetti(at: CGPoint(x: self.size.width / 2, y: self.size.height * 0.3), count: 80))
            }]))
        }

        let again = Button("Ещё полёт!", icon: "🚀", width: 250, height: 60, color: Palette.sun, fontSize: 21) { [weak self] in
            guard let self = self else { return }
            SceneRouter.go(to: GameScene(size: self.size, startStep: self.startStep), from: self)
        }
        again.position = CGPoint(x: 0, y: -height / 2 + 112 * s)
        again.wiggleForever()
        panel.addChild(again)

        let home = Button("Домой", icon: "🏠", width: 200, height: 50, color: Palette.lavender, fontSize: 18) { [weak self] in
            guard let self = self else { return }
            SceneRouter.go(to: MenuScene(size: self.size), from: self)
        }
        home.position = CGPoint(x: 0, y: -height / 2 + 45 * s)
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

        let title = SKLabelNode.make("Передышка", size: 30 * s, color: Palette.text, font: Fonts.title)
        title.position = CGPoint(x: 0, y: 115 * s)
        panel.addChild(title)
        let info = SKLabelNode.make("\(Int(meters)) м  ·  ✨ \(runLights)  ·  🐾 \(runFriends.count)", size: 16 * s,
                                    color: Palette.textSoft, font: Fonts.body)
        info.position = CGPoint(x: 0, y: 78 * s)
        panel.addChild(info)

        let resume = Button("Продолжить", icon: "▶️", width: 250, height: 60, color: Palette.mint, fontSize: 20) { [weak self] in
            self?.togglePause()
        }
        resume.position = CGPoint(x: 0, y: 15 * s)
        panel.addChild(resume)

        let home = Button("Домой", icon: "🏠", width: 250, height: 56, color: Palette.lavender, fontSize: 19) { [weak self] in
            guard let self = self else { return }
            let result = Save.RunResult(distance: Int(self.meters), lights: self.runLights, friends: self.runFriends,
                                        worldStep: self.director.step, dremas: self.dremasThisRun,
                                        powers: self.powersThisRun, events: self.eventsThisRun)
            Save.shared.record(result)
            _ = Badges.check(lastRunDistance: Int(self.meters))
            SceneRouter.go(to: MenuScene(size: self.size), from: self)
        }
        home.position = CGPoint(x: 0, y: -60 * s)
        panel.addChild(home)

        let note = SKLabelNode.make("Огоньки сохранятся 💛", size: 13 * s, color: Palette.textSoft, font: Fonts.body)
        note.position = CGPoint(x: 0, y: -125 * s)
        panel.addChild(note)

        panel.popIn()
        addChild(node)
        overlay = node
    }

    // MARK: - HUD

    private func refreshHUD() {
        hud.setLight(light)
        hud.setDistance(Int(meters))
        hud.setLights(runLights)
        hud.setFriends(runFriends.count)
        var parts: [String] = []
        if magnetTimer > 0 { parts.append("🧲\(Int(ceil(magnetTimer)))") }
        if rocketTimer > 0 { parts.append("🚀\(Int(ceil(rocketTimer)))") }
        if doubleTimer > 0 { parts.append("✨×2 \(Int(ceil(doubleTimer)))") }
        if rainbowTimer > 0 { parts.append("🌈\(Int(ceil(rainbowTimer)))") }
        if hasShield { parts.append("🛡") }
        hud.setPowers(parts.joined(separator: "   "))
    }

    // MARK: - Касания

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let p = touch.location(in: self)

        if let s = story {
            s.handleTap(at: p, in: self)
            return
        }
        if let o = overlay {
            pressButton(at: p, inside: o)
            return
        }
        if pressButton(at: p) { return }
        guard state == .playing, activeTouch == nil else { return }
        activeTouch = touch
        touchOffset = lumi.position - p
        target = lumi.position
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard state == .playing, let t = activeTouch, touches.contains(t) else { return }
        target = t.location(in: self) + touchOffset
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = activeTouch, touches.contains(t) { activeTouch = nil }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = activeTouch, touches.contains(t) { activeTouch = nil }
    }
}
