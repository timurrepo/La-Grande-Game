//
//  SoundEngine.swift
//  Звуковая система без аудиофайлов: всё синтезируется на лету.
//  Музыка для каждого района, шаги по разным поверхностям, природа, моторы,
//  «голоса» прохожих, звуки строительства и эхо в помещениях.
//

import AVFoundation

enum Surface { case asphalt, grass, wood, water, metal }

enum MusicTrack: String {
    case downtown, park, docks, hills, festival, interior, creator, night
}

final class SoundEngine {
    static let shared = SoundEngine()

    private let engine = AVAudioEngine()
    private let sr: Double = 44100
    private let format: AVAudioFormat
    private var sfx: [AVAudioPlayerNode] = []
    private var sfxIndex = 0
    private let musicA = AVAudioPlayerNode()
    private let musicB = AVAudioPlayerNode()
    private var musicOnA = true
    private let ambience = AVAudioPlayerNode()
    private let motor = AVAudioPlayerNode()
    private let motorSpeed = AVAudioUnitVarispeed()
    private let reverb = AVAudioUnitReverb()
    private var cache: [String: AVAudioPCMBuffer] = [:]
    private var musicCache: [MusicTrack: AVAudioPCMBuffer] = [:]
    private(set) var currentTrack: MusicTrack?
    private var currentAmbience = ""
    private var musicFade: Float = 1
    private var started = false
    private let queue = DispatchQueue(label: "lumi.music", qos: .userInitiated)

    var musicVolume: Float = 0.45
    var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "lumi3.sound") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: "lumi3.sound")
            engine.mainMixerNode.outputVolume = newValue ? 1 : 0
        }
    }

    private init() {
        format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
    }

    // MARK: - Запуск

    func start() {
        guard !started else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {}
        let mixer = engine.mainMixerNode
        for _ in 0..<10 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: mixer, format: format)
            sfx.append(p)
        }
        for p in [musicA, musicB] {
            engine.attach(p)
            engine.connect(p, to: mixer, format: format)
            p.volume = 0
        }
        engine.attach(reverb)
        reverb.loadFactoryPreset(.mediumRoom)
        reverb.wetDryMix = 0
        engine.attach(ambience)
        engine.connect(ambience, to: reverb, format: format)
        engine.connect(reverb, to: mixer, format: format)
        engine.attach(motor)
        engine.attach(motorSpeed)
        engine.connect(motor, to: motorSpeed, format: format)
        engine.connect(motorSpeed, to: mixer, format: format)
        motor.volume = 0
        do {
            try engine.start()
            started = true
        } catch {
            started = false
        }
        mixer.outputVolume = enabled ? 1 : 0
    }

    /// Перезапускает движок после прерываний (звонок, Siri). false — звук сейчас недоступен.
    private func ensureRunning() -> Bool {
        guard started else { return false }
        if !engine.isRunning {
            do { try engine.start() } catch { return false }
        }
        return engine.isRunning
    }

    func stopAll() {
        guard started else { return }
        musicA.stop()
        musicB.stop()
        ambience.stop()
        motor.stop()
        currentTrack = nil
        currentAmbience = ""
    }

    // MARK: - Синтез

    private func buffer(seconds: Double, _ fill: (UnsafeMutablePointer<Float>, Int) -> Void) -> AVAudioPCMBuffer {
        buffer(frames: Int(seconds * sr), fill)
    }

    private func buffer(frames count: Int, _ fill: (UnsafeMutablePointer<Float>, Int) -> Void) -> AVAudioPCMBuffer {
        let frames = AVAudioFrameCount(max(1, count))
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buf.frameLength = frames
        if let ptr = buf.floatChannelData?[0] {
            for i in 0..<Int(frames) { ptr[i] = 0 }
            fill(ptr, Int(frames))
        }
        return buf
    }

    private static func osc(_ wave: Int, _ phase: Double) -> Double {
        let p = phase - floor(phase)
        switch wave {
        case 0: return sin(p * 2 * .pi)
        case 1: return p < 0.5 ? 1 : -1
        case 2: return 2 * p - 1
        default: return 1 - 4 * abs(p - 0.5)
        }
    }

    private func tone(_ freq: Double, _ dur: Double, wave: Int = 0, vol: Double = 0.4,
                      attack: Double = 0.005, slide: Double = 0) -> AVAudioPCMBuffer {
        buffer(seconds: dur) { p, n in
            var phase = 0.0
            for i in 0..<n {
                let t = Double(i) / sr
                let f = freq + slide * t / dur
                phase += f / sr
                let env = min(1, t / attack) * pow(1 - t / dur, 2)
                p[i] = Float(SoundEngine.osc(wave, phase) * env * vol)
            }
        }
    }

    private func noise(_ dur: Double, vol: Double, lowpass: Double, decay: Double = 2) -> AVAudioPCMBuffer {
        buffer(seconds: dur) { p, n in
            var y = 0.0
            for i in 0..<n {
                let t = Double(i) / dur / sr
                let x = Double.random(in: -1...1)
                y += lowpass * (x - y)
                p[i] = Float(y * vol * pow(1 - t, decay))
            }
        }
    }

    private func cached(_ key: String, _ make: () -> AVAudioPCMBuffer) -> AVAudioPCMBuffer {
        if let b = cache[key] { return b }
        let b = make()
        cache[key] = b
        return b
    }

    private func play(_ buf: AVAudioPCMBuffer, volume: Float = 1, pitch: Float = 1) {
        guard enabled, ensureRunning() else { return }
        let p = sfx[sfxIndex]
        sfxIndex = (sfxIndex + 1) % sfx.count
        p.stop()
        p.volume = volume
        p.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
        p.play()
    }

    // MARK: - Эффекты

    func step(_ surface: Surface) {
        let key: String
        switch surface {
        case .asphalt: key = "step.asphalt"
        case .grass: key = "step.grass"
        case .wood: key = "step.wood"
        case .water: key = "step.water"
        case .metal: key = "step.metal"
        }
        let buf = cached(key) {
            switch surface {
            case .asphalt: return noise(0.07, vol: 0.5, lowpass: 0.35, decay: 4)
            case .grass: return noise(0.12, vol: 0.45, lowpass: 0.08, decay: 2)
            case .wood: return mix([noise(0.06, vol: 0.3, lowpass: 0.3, decay: 4), tone(190, 0.09, wave: 3, vol: 0.35)])
            case .water: return mix([noise(0.16, vol: 0.35, lowpass: 0.15), tone(520, 0.08, vol: 0.15, slide: 400)])
            case .metal: return mix([noise(0.05, vol: 0.3, lowpass: 0.6, decay: 5), tone(880, 0.12, wave: 3, vol: 0.12)])
            }
        }
        play(buf, volume: Float.rand(0.5, 0.8))
    }

    func jump() { play(cached("jump") { tone(300, 0.15, wave: 3, vol: 0.3, slide: 300) }, volume: 0.6) }
    func land() { play(cached("land") { noise(0.1, vol: 0.5, lowpass: 0.1, decay: 3) }, volume: 0.7) }
    func coin() { play(cached("coin") { mix([tone(988, 0.08, wave: 1, vol: 0.15), delayed(tone(1319, 0.2, wave: 1, vol: 0.15), 0.07)]) }, volume: 0.6) }
    func click() { play(cached("click") { tone(1200, 0.03, wave: 1, vol: 0.12) }, volume: 0.5) }
    func place() { play(cached("place") { mix([tone(140, 0.14, vol: 0.6, slide: -60), noise(0.05, vol: 0.3, lowpass: 0.4, decay: 4)]) }) }
    func breakPart() { play(cached("break") { noise(0.25, vol: 0.6, lowpass: 0.5, decay: 2) }) }
    func crash() { play(cached("crash") { mix([noise(0.5, vol: 0.8, lowpass: 0.45, decay: 2), tone(70, 0.4, vol: 0.5, slide: -40)]) }) }
    func horn() { play(cached("horn") { mix([tone(392, 0.45, wave: 1, vol: 0.12), tone(494, 0.45, wave: 1, vol: 0.12)]) }) }
    func door() { play(cached("door") { mix([tone(220, 0.25, wave: 3, vol: 0.3, slide: -80), noise(0.2, vol: 0.2, lowpass: 0.2)]) }) }
    func success() {
        play(cached("success") {
            mix([tone(523, 0.15, wave: 1, vol: 0.12), delayed(tone(659, 0.15, wave: 1, vol: 0.12), 0.12),
                 delayed(tone(784, 0.3, wave: 1, vol: 0.12), 0.24), delayed(tone(1047, 0.4, wave: 3, vol: 0.2), 0.36)])
        })
    }
    func fail() { play(cached("fail") { mix([tone(392, 0.25, wave: 2, vol: 0.12), delayed(tone(262, 0.5, wave: 2, vol: 0.12), 0.22)]) }) }
    func thunder() { play(cached("thunder") { noise(2.5, vol: 0.9, lowpass: 0.03, decay: 1.2) }, volume: 1) }
    func siren() { play(cached("siren") { tone(700, 0.9, wave: 3, vol: 0.18, slide: 400) }, volume: 0.6) }
    func whoosh() { play(cached("whoosh") { noise(0.35, vol: 0.4, lowpass: 0.15, decay: 1) }) }

    func bird() {
        let base = Double.random(in: 2200...3400)
        let buf = mix([tone(base, 0.09, vol: 0.08, slide: 600), delayed(tone(base * 1.1, 0.12, vol: 0.07, slide: -500), 0.11)])
        play(buf, volume: Float.rand(0.3, 0.6))
    }

    /// «Голос» прохожего — короткая тарабарщина с разной высотой.
    func voice(pitch: Double, mood: Int = 0) {
        var parts: [AVAudioPCMBuffer] = []
        let syllables = Int.random(in: 3...6)
        for i in 0..<syllables {
            let f = pitch * Double.random(in: 0.85...1.25) * (mood == 1 ? 1.2 : 1)
            parts.append(delayed(tone(f, 0.07, wave: 3, vol: 0.12, slide: Double.random(in: -60...80)), Double(i) * 0.085))
        }
        play(mix(parts), volume: 0.7)
    }

    private func delayed(_ b: AVAudioPCMBuffer, _ delay: Double) -> AVAudioPCMBuffer {
        let offset = Int(delay * sr)
        let length = Int(b.frameLength)
        return buffer(frames: length + offset) { p, n in
            if let src = b.floatChannelData?[0] {
                for i in 0..<length where i + offset < n { p[i + offset] = src[i] }
            }
        }
    }

    private func mix(_ list: [AVAudioPCMBuffer]) -> AVAudioPCMBuffer {
        let maxLen = list.map { Int($0.frameLength) }.max() ?? 1
        return buffer(frames: maxLen) { p, n in
            for b in list {
                guard let src = b.floatChannelData?[0] else { continue }
                for i in 0..<min(Int(b.frameLength), n) { p[i] += src[i] }
            }
        }
    }

    // MARK: - Мотор

    func setMotor(active: Bool, speed: Float) {
        guard ensureRunning() else { return }
        if active {
            if !motor.isPlaying {
                let buf = cached("motor") {
                    buffer(seconds: 0.5) { p, n in
                        var phase = 0.0
                        for i in 0..<n {
                            phase += 55 / sr
                            let v = SoundEngine.osc(2, phase) * 0.5 + SoundEngine.osc(1, phase * 2) * 0.15 + Double.random(in: -0.05...0.05)
                            p[i] = Float(v * 0.35)
                        }
                    }
                }
                motor.scheduleBuffer(buf, at: nil, options: .loops, completionHandler: nil)
                motor.play()
            }
            motor.volume = enabled ? 0.25 + 0.25 * speed : 0
            motorSpeed.rate = 0.7 + 1.5 * speed
        } else if motor.isPlaying {
            motor.volume = 0
            motor.stop()
        }
    }

    // MARK: - Атмосфера

    /// name: "city", "park", "rain", "indoor", "docks", "none".
    func setAmbience(_ name: String, indoor: Bool = false) {
        guard ensureRunning() else { return }
        reverb.wetDryMix = indoor ? 45 : 0
        guard name != currentAmbience else { return }
        currentAmbience = name
        ambience.stop()
        guard name != "none" else { return }
        let buf = cached("amb." + name) {
            switch name {
            case "rain": return noise(4, vol: 0.35, lowpass: 0.5, decay: 0)
            case "park": return noise(4, vol: 0.08, lowpass: 0.02, decay: 0)
            case "docks":
                return mix([noise(4, vol: 0.18, lowpass: 0.015, decay: 0), tone(60, 4, vol: 0.05)])
            case "indoor": return mix([noise(4, vol: 0.04, lowpass: 0.01, decay: 0), tone(120, 4, vol: 0.02)])
            default: return mix([noise(4, vol: 0.12, lowpass: 0.03, decay: 0), tone(90, 4, wave: 3, vol: 0.02)])
            }
        }
        ambience.volume = enabled ? 0.8 : 0
        ambience.scheduleBuffer(buf, at: nil, options: .loops, completionHandler: nil)
        ambience.play()
    }

    // MARK: - Музыка

    func playMusic(_ track: MusicTrack) {
        guard started, track != currentTrack else { return }
        currentTrack = track
        if let buf = musicCache[track] {
            crossfade(to: buf)
            return
        }
        queue.async { [weak self] in
            guard let self = self else { return }
            let buf = self.composeMusic(track)
            DispatchQueue.main.async {
                self.musicCache[track] = buf
                if self.currentTrack == track { self.crossfade(to: buf) }
            }
        }
    }

    private func crossfade(to buf: AVAudioPCMBuffer) {
        guard ensureRunning() else { return }
        let incoming = musicOnA ? musicB : musicA
        let outgoing = musicOnA ? musicA : musicB
        musicOnA.toggle()
        incoming.stop()
        incoming.volume = 0
        incoming.scheduleBuffer(buf, at: nil, options: .loops, completionHandler: nil)
        incoming.play()
        musicFade = 0
        fadePlayers = (incoming, outgoing)
    }

    private var fadePlayers: (AVAudioPlayerNode, AVAudioPlayerNode)?

    /// Вызывать каждый кадр — плавные переходы музыки.
    func update(dt: Double) {
        guard let (incoming, outgoing) = fadePlayers else { return }
        musicFade = min(1, musicFade + Float(dt) / 2)
        incoming.volume = musicVolume * musicFade
        outgoing.volume = musicVolume * (1 - musicFade)
        if musicFade >= 1 {
            outgoing.stop()
            fadePlayers = nil
        }
    }

    /// Процедурный композитор: аккорды, бас, арпеджио и барабаны — свой стиль для каждого района.
    private func composeMusic(_ track: MusicTrack) -> AVAudioPCMBuffer {
        struct Style {
            let bpm: Double
            let root: Double
            let chords: [[Int]]
            let arpWave: Int
            let drums: Bool
            let swing: Double
            let padVol: Double
        }
        let minor: [[Int]] = [[0, 3, 7], [-4, 0, 3], [-7, -3, 0], [-2, 2, 5]]
        let major: [[Int]] = [[0, 4, 7], [-3, 0, 4], [-7, -3, 0], [-5, -1, 2]]
        let style: Style
        switch track {
        case .downtown: style = Style(bpm: 104, root: 110, chords: minor, arpWave: 1, drums: true, swing: 0, padVol: 0.08)
        case .park: style = Style(bpm: 84, root: 130.8, chords: major, arpWave: 3, drums: true, swing: 0.12, padVol: 0.07)
        case .docks: style = Style(bpm: 90, root: 98, chords: [[0, 3, 7], [1, 5, 8], [-2, 2, 5], [0, 3, 7]], arpWave: 2, drums: true, swing: 0.05, padVol: 0.09)
        case .hills: style = Style(bpm: 76, root: 146.8, chords: major, arpWave: 0, drums: false, swing: 0, padVol: 0.1)
        case .festival: style = Style(bpm: 124, root: 130.8, chords: major, arpWave: 1, drums: true, swing: 0, padVol: 0.07)
        case .interior: style = Style(bpm: 92, root: 116.5, chords: [[0, 4, 7, 11], [-3, 0, 4, 7], [2, 5, 9, 12], [-5, -1, 2, 5]], arpWave: 3, drums: true, swing: 0.15, padVol: 0.07)
        case .creator: style = Style(bpm: 100, root: 123.5, chords: major, arpWave: 3, drums: true, swing: 0.08, padVol: 0.06)
        case .night: style = Style(bpm: 70, root: 103.8, chords: minor, arpWave: 0, drums: false, swing: 0, padVol: 0.1)
        }
        let beat = 60 / style.bpm
        let bars = 8
        let seconds = beat * 4 * Double(bars)
        let sr = self.sr
        func freq(_ semis: Int, _ base: Double) -> Double { base * pow(2, Double(semis) / 12) }

        return buffer(seconds: seconds) { p, n in
            // Пэд
            for bar in 0..<bars {
                let chord = style.chords[bar % style.chords.count]
                let start = Int(Double(bar) * beat * 4 * sr)
                let len = Int(beat * 4 * sr)
                for note in chord {
                    let f = freq(note, style.root * 2)
                    var phase = 0.0
                    for i in 0..<len where start + i < n {
                        phase += f / sr
                        let t = Double(i) / Double(len)
                        let env = min(1, t * 8) * min(1, (1 - t) * 6)
                        let v = (sin(phase * 2 * .pi) + 0.3 * sin(phase * 4 * .pi + 0.5)) * style.padVol * env
                        p[start + i] += Float(v)
                    }
                }
                // Бас
                for b in 0..<4 {
                    let bs = start + Int(Double(b) * beat * sr)
                    let bl = Int(beat * 0.9 * sr)
                    let f = freq(chord[0], style.root / 2)
                    var phase = 0.0
                    for i in 0..<bl where bs + i < n {
                        phase += f / sr
                        let t = Double(i) / Double(bl)
                        p[bs + i] += Float(SoundEngine.osc(3, phase) * 0.22 * pow(1 - t, 1.5))
                    }
                }
                // Арпеджио (восьмые)
                for e in 0..<8 {
                    let swingOffset = e % 2 == 1 ? style.swing * beat : 0
                    let es = start + Int((Double(e) * beat / 2 + swingOffset) * sr)
                    let el = Int(beat * 0.45 * sr)
                    let note = chord[(e + bar) % chord.count] + (e >= 4 ? 12 : 0)
                    let f = freq(note, style.root * 2)
                    var phase = 0.0
                    for i in 0..<el where es + i < n {
                        phase += f / sr
                        let t = Double(i) / Double(el)
                        p[es + i] += Float(SoundEngine.osc(style.arpWave, phase) * 0.05 * pow(1 - t, 3))
                    }
                }
                // Барабаны
                guard style.drums else { continue }
                for b in 0..<8 {
                    let ds = start + Int(Double(b) * beat / 2 * sr)
                    if b % 4 == 0 {
                        var phase = 0.0
                        for i in 0..<Int(0.25 * sr) where ds + i < n {
                            let t = Double(i) / (0.25 * sr)
                            phase += (50 + 120 * pow(1 - t, 6)) / sr
                            p[ds + i] += Float(sin(phase * 2 * .pi) * 0.5 * pow(1 - t, 2))
                        }
                    }
                    if b % 4 == 2 {
                        var y = 0.0
                        for i in 0..<Int(0.18 * sr) where ds + i < n {
                            let t = Double(i) / (0.18 * sr)
                            y += 0.4 * (Double.random(in: -1...1) - y)
                            p[ds + i] += Float(y * 0.25 * pow(1 - t, 3))
                        }
                    }
                    var hy = 0.0
                    var last = 0.0
                    for i in 0..<Int(0.04 * sr) where ds + i < n {
                        let t = Double(i) / (0.04 * sr)
                        let x = Double.random(in: -1...1)
                        hy = x - last
                        last = x
                        p[ds + i] += Float(hy * 0.05 * pow(1 - t, 4))
                    }
                }
            }
            // Мягкий лимитер
            for i in 0..<n { p[i] = Float(tanh(Double(p[i]) * 1.2)) }
        }
    }
}
