import UIKit
import AVFoundation

struct LearningLesson: Codable {
    let id: Int
    let titleEN: String
    let titleRU: String
    let textEN: String
    let textRU: String
    var title: String { Studio.t(titleEN, titleRU) }
    var transcript: String { Studio.t(textEN, textRU) }
    var audioName: String { "lesson-\(id)-\(Studio.ru ? "ru" : "en")" }
}

enum LessonCatalog {
    static func load() -> [LearningLesson] {
        guard let url = Bundle.main.url(forResource: "lessons", withExtension: "json", subdirectory: "LearningLibrary"),
              let data = try? Data(contentsOf: url),
              let lessons = try? JSONDecoder().decode([LearningLesson].self, from: data) else { return [] }
        return lessons
    }
    static var key: String { "praxis.lessons." + (Accounts.shared.current?.email ?? "none") }
    static var completed: [Int] { UserDefaults.standard.array(forKey: key) as? [Int] ?? [] }
    static func mark(_ id: Int) { UserDefaults.standard.set(Array(Set(completed + [id])).sorted(), forKey: key) }
}

final class LibraryController: StudioPage {
    private let lessons = LessonCatalog.load()
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        clear()
        heading(Studio.t("Learning library", "Библиотека обучения"))
        detail(Studio.t("Short practical lessons with offline narration and exercises.", "Короткие практические уроки с офлайн-озвучкой и упражнениями."))
        button(Studio.t("Search lessons", "Поиск уроков"), action: #selector(searchLessons)); button(Studio.t("Saved lessons", "Сохранённые уроки"), action: #selector(savedLessons))
        let done = LessonCatalog.completed.count
        stack.addArrangedSubview(Studio.card([Studio.text("\(done) / \(lessons.count)", 28, .bold, color: Studio.teal), Studio.text(Studio.t("Lessons completed", "Уроков завершено"))]))
        if lessons.isEmpty { detail(Studio.t("Learning content is unavailable.", "Учебные материалы недоступны.")) }
        for (index, lesson) in lessons.enumerated() {
            let action = Studio.action(LessonCatalog.completed.contains(lesson.id) ? Studio.t("Review lesson", "Повторить урок") : Studio.t("Open lesson", "Открыть урок"), target: self, selector: #selector(openLesson(_:)))
            action.tag = index
            stack.addArrangedSubview(Studio.card([Studio.text(String(format: "%02d", lesson.id), 13, .medium, color: Studio.teal), Studio.text(lesson.title, 21, .semibold), action]))
        }
    }
    @objc private func searchLessons() { navigationController?.pushViewController(SearchController(), animated:true) }
    @objc private func savedLessons() { navigationController?.pushViewController(SavedController(), animated:true) }
    @objc private func openLesson(_ sender: UIButton) {
        guard lessons.indices.contains(sender.tag) else { return }
        navigationController?.pushViewController(LessonController(lesson: lessons[sender.tag]), animated: true)
    }
}

final class LessonController: StudioPage, AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    private let lesson: LearningLesson
    private var player: AVAudioPlayer?
    private let speech = AVSpeechSynthesizer()
    private var activeUtterance: AVSpeechUtterance?
    private var selectedVoice: AVSpeechSynthesisVoice?
    private var spokenProgress: Float = 0
    private var speechRate: Float = 0.9
    private let status = UILabel()
    private let source = UILabel()
    private let playButton = UIButton(type: .system)
    private let voiceButton = UIButton(type: .system)
    private let slider = UISlider()
    private let speechProgress = UIProgressView(progressViewStyle: .default)
    private var timer: Timer?
    private var language: String { Studio.ru ? "ru-RU" : "en-US" }
    private var preferenceKey: String { "praxis.narration.voice." + language }

    init(lesson: LearningLesson) { self.lesson = lesson; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError("Programmatic UI") }

    override func viewDidLoad() {
        super.viewDidLoad()
        heading(lesson.title)
        detail(Studio.t("Listen or read · Offline lesson", "Слушать или читать · Офлайн-урок"))
        speech.delegate = self
        status.font = .monospacedDigitSystemFont(ofSize: 15, weight: .medium)
        status.textColor = Theme.secondary
        source.font = .systemFont(ofSize: 13)
        source.textColor = Theme.secondary
        source.numberOfLines = 0
        slider.minimumValue = 0; slider.maximumValue = 1
        slider.addTarget(self, action: #selector(seek(_:)), for: .valueChanged)
        speechProgress.progressTintColor = Studio.teal
        configureButton(playButton, #selector(togglePlayback))
        configureButton(voiceButton, #selector(chooseVoice))
        let restart = Studio.action(Studio.t("Start over", "С начала"), target: self, selector: #selector(restartPlayback))
        let rate = UISegmentedControl(items: ["0.8×", "1×", "1.2×"])
        rate.selectedSegmentIndex = 1
        rate.addTarget(self, action: #selector(changeRate(_:)), for: .valueChanged)

        // Prefer reviewed recordings, if supplied at build time. No network requests.
        for ext in ["m4a", "mp3"] {
            if let url = Bundle.main.url(forResource: lesson.audioName, withExtension: ext, subdirectory: "LearningLibrary"),
               let audio = try? AVAudioPlayer(contentsOf: url), audio.duration > 0 {
                player = audio; audio.delegate = self; audio.enableRate = true; audio.prepareToPlay(); break
            }
        }
        if player == nil {
            let stored = UserDefaults.standard.string(forKey: preferenceKey)
            selectedVoice = availableVoices().first { $0.identifier == stored } ?? availableVoices().first ?? AVSpeechSynthesisVoice(language: language)
        }
        speechRate = 1
        slider.isHidden = player == nil
        speechProgress.isHidden = player != nil
        voiceButton.isHidden = player != nil
        stack.addArrangedSubview(Studio.card([source, status, slider, speechProgress, playButton, restart, voiceButton, rate]))
        if player == nil {
            detail(Studio.t("For more natural speech, download an enhanced voice in iOS Settings before going offline. Voice availability depends on your device.", "Для более естественной речи заранее скачайте улучшенный голос в настройках iOS. Наличие голосов зависит от устройства."))
        }
        updatePlayback()
        label(Studio.t("Transcript & practice", "Текст и практика"), style: .title2)
        stack.addArrangedSubview(Studio.text(lesson.transcript, 17))
        button(Studio.t("Save / remove bookmark", "Добавить / убрать закладку"), action: #selector(bookmark))
        button(Studio.t("Mark as completed", "Отметить как пройденный"), action: #selector(completeLesson), primary: true)
    }
    private func configureButton(_ button: UIButton, _ action: Selector) {
        button.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        button.titleLabel?.numberOfLines = 2
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        button.addTarget(self, action: action, for: .touchUpInside)
    }
    private func availableVoices() -> [AVSpeechSynthesisVoice] {
        let prefix = String(language.prefix(2))
        return AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix(prefix) }.sorted {
            if $0.quality.rawValue != $1.quality.rawValue { return $0.quality.rawValue > $1.quality.rawValue }
            if ($0.language == language) != ($1.language == language) { return $0.language == language }
            return $0.name < $1.name
        }
    }
    @objc private func chooseVoice() {
        let picker = UIAlertController(title: Studio.t("Narration voice", "Голос озвучки"), message: Studio.t("Voices available on this device", "Голоса, доступные на устройстве"), preferredStyle: .alert)
        for voice in availableVoices() {
            let quality = voice.quality == .default ? "" : Studio.t(" · Enhanced quality", " · Улучшенное качество")
            picker.addAction(UIAlertAction(title: voice.name + " · " + voice.language + quality, style: .default) { [weak self] _ in
                guard let self = self else { return }
                self.stopSpeech(); self.selectedVoice = voice
                UserDefaults.standard.set(voice.identifier, forKey: self.preferenceKey)
                self.updatePlayback()
            })
        }
        picker.addAction(UIAlertAction(title: Studio.t("Cancel", "Отмена"), style: .cancel))
        present(picker, animated: true)
    }
    private func configureAudioSession() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [])
        try? AVAudioSession.sharedInstance().setActive(true)
    }
    @objc private func togglePlayback() {
        if let p = player {
            if p.isPlaying { p.pause(); timer?.invalidate(); timer = nil }
            else {
                configureAudioSession()
                if p.currentTime >= p.duration { p.currentTime = 0 }
                guard p.play() else { alert("Audio", Studio.t("Unable to play audio.", "Не удалось воспроизвести аудио.")); return }
                timer?.invalidate()
                timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.updatePlayback() }
            }
        } else if speech.isPaused { configureAudioSession(); speech.continueSpeaking() }
        else if speech.isSpeaking { speech.pauseSpeaking(at: .immediate) }
        else {
            guard let voice = selectedVoice else { alert("Audio", Studio.t("No compatible voice installed.", "Подходящий голос не установлен.")); return }
            configureAudioSession()
            let u = AVSpeechUtterance(string: lesson.transcript)
            u.voice = voice
            u.rate = AVSpeechUtteranceDefaultSpeechRate * speechRate * 0.92
            u.pitchMultiplier = 1.0
            spokenProgress = 0; activeUtterance = u; speech.speak(u)
        }
        updatePlayback()
    }
    @objc private func restartPlayback() {
        if let p = player { p.pause(); p.currentTime = 0; timer?.invalidate(); timer = nil }
        else { stopSpeech() }
        updatePlayback()
    }
    private func stopSpeech() { activeUtterance = nil; speech.stopSpeaking(at: .immediate); spokenProgress = 0 }
    @objc private func changeRate(_ sender: UISegmentedControl) {
        let rates: [Float] = [0.8, 1, 1.2]
        guard rates.indices.contains(sender.selectedSegmentIndex) else { return }
        speechRate = rates[sender.selectedSegmentIndex]
        if let p = player { p.rate = speechRate }
        else { stopSpeech() } // New rate applies on next playback.
        updatePlayback()
    }
    @objc private func seek(_ sender: UISlider) { if let p = player { p.currentTime = Double(sender.value) * p.duration }; updatePlayback() }
    private func clock(_ time: TimeInterval) -> String { let n = Int(max(0,time)); return String(format: "%d:%02d", n / 60, n % 60) }
    private func updatePlayback() {
        if let p = player {
            source.text = Studio.t("Recorded narration · Offline", "Готовая озвучка · Офлайн")
            status.text = "\(clock(p.currentTime)) / \(clock(p.duration))"
            if !slider.isTracking { slider.value = Float(p.currentTime / max(1,p.duration)) }
            playButton.setTitle(p.isPlaying ? Studio.t("Pause", "Пауза") : Studio.t("Play audio", "Воспроизвести"), for: .normal)
        } else {
            source.text = Studio.t("Apple device voice · No streaming", "Голос Apple на устройстве · Без стриминга")
            voiceButton.setTitle(Studio.t("Voice: ", "Голос: ") + (selectedVoice?.name ?? "—"), for: .normal)
            status.text = Studio.t("Reading progress: ", "Прогресс чтения: ") + "\(Int(spokenProgress * 100))%"
            speechProgress.progress = spokenProgress
            playButton.setTitle(speech.isPaused ? Studio.t("Resume", "Продолжить") : speech.isSpeaking ? Studio.t("Pause", "Пауза") : Studio.t("Listen to lesson", "Прослушать урок"), for: .normal)
        }
    }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.activeUtterance === utterance else { return }
            self.spokenProgress = min(1, Float(NSMaxRange(characterRange)) / Float(max(1, (utterance.speechString as NSString).length)))
            self.updatePlayback()
        }
    }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.activeUtterance === utterance else { return }
            self.activeUtterance = nil; self.spokenProgress = 1; self.updatePlayback()
        }
    }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didPause utterance: AVSpeechUtterance) { DispatchQueue.main.async { [weak self] in self?.updatePlayback() } }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didContinue utterance: AVSpeechUtterance) { DispatchQueue.main.async { [weak self] in self?.updatePlayback() } }
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) { timer?.invalidate(); timer = nil; player.currentTime = 0; updatePlayback() }
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated); player?.pause(); timer?.invalidate(); timer = nil; stopSpeech(); updatePlayback()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
    deinit { timer?.invalidate(); speech.stopSpeaking(at: .immediate) }
    @objc private func bookmark() { let already = WorkspaceData.value.bookmarks.contains(lesson.id); WorkspaceData.update { if already { $0.bookmarks.removeAll { $0 == lesson.id } } else { $0.bookmarks.append(lesson.id) } }; alert("Praxis Lab", already ? Studio.t("Bookmark removed", "Закладка удалена") : Studio.t("Lesson saved", "Урок сохранён")) }
    @objc private func completeLesson() { LessonCatalog.mark(lesson.id); navigationController?.popViewController(animated: true) }
}
