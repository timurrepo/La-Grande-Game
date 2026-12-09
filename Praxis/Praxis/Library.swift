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
        detail(Studio.t("Short practical lessons with offline audio and exercises. Narration uses synthetic speech.", "Короткие практические уроки с офлайн-аудио и упражнениями. Озвучка синтезированная."))
        let done = LessonCatalog.completed.count
        stack.addArrangedSubview(Studio.card([Studio.text("\(done) / \(lessons.count)", 28, .bold, color: Studio.teal), Studio.text(Studio.t("Lessons completed", "Уроков завершено"))]))
        if lessons.isEmpty { detail(Studio.t("Learning content is unavailable.", "Учебные материалы недоступны.")) }
        for (index, lesson) in lessons.enumerated() {
            let action = Studio.action(LessonCatalog.completed.contains(lesson.id) ? Studio.t("Review lesson", "Повторить урок") : Studio.t("Open lesson", "Открыть урок"), target: self, selector: #selector(openLesson(_:)))
            action.tag = index
            stack.addArrangedSubview(Studio.card([Studio.text(String(format: "%02d", lesson.id), 13, .medium, color: Studio.teal), Studio.text(lesson.title, 21, .semibold), action]))
        }
    }
    @objc private func openLesson(_ sender: UIButton) {
        guard lessons.indices.contains(sender.tag) else { return }
        navigationController?.pushViewController(LessonController(lesson: lessons[sender.tag]), animated: true)
    }
}

final class LessonController: StudioPage, AVAudioPlayerDelegate {
    private let lesson: LearningLesson
    private var player: AVAudioPlayer?
    private let status = UILabel()
    private let playButton = UIButton(type: .system)
    private let slider = UISlider()
    private var timer: Timer?
    init(lesson: LearningLesson) { self.lesson = lesson; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError("Programmatic UI") }
    override func viewDidLoad() {
        super.viewDidLoad()
        heading(lesson.title)
        detail(Studio.t("Listen or read · Offline lesson", "Слушать или читать · Офлайн-урок"))
        status.font = .monospacedDigitSystemFont(ofSize: 15, weight: .medium)
        status.textColor = Theme.secondary
        slider.minimumValue = 0; slider.maximumValue = 1
        slider.addTarget(self, action: #selector(seek(_:)), for: .valueChanged)
        playButton.setTitle(Studio.t("Play audio", "Воспроизвести"), for: .normal)
        playButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        playButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        playButton.addTarget(self, action: #selector(togglePlayback), for: .touchUpInside)
        stack.addArrangedSubview(Studio.card([status, slider, playButton]))
        if let url = Bundle.main.url(forResource: lesson.audioName, withExtension: "m4a", subdirectory: "LearningLibrary") {
            player = try? AVAudioPlayer(contentsOf: url)
            player?.delegate = self; player?.prepareToPlay()
        }
        playButton.isEnabled = player != nil
        slider.isEnabled = player != nil
        updatePlayback()
        label(Studio.t("Transcript & practice", "Текст и практика"), style: .title2)
        let text = Studio.text(lesson.transcript, 17)
        stack.addArrangedSubview(text)
        button(Studio.t("Mark as completed", "Отметить как пройденный"), action: #selector(completeLesson), primary: true)
    }
    @objc private func togglePlayback() {
        guard let player = player else { return }
        if player.isPlaying { player.pause(); timer?.invalidate(); timer = nil }
        else {
            if player.currentTime >= player.duration { player.currentTime = 0 }
            guard player.play() else { alert("Audio", Studio.t("Unable to play audio.", "Не удалось воспроизвести аудио.")); return }
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.updatePlayback() }
        }
        updatePlayback()
    }
    @objc private func seek(_ sender: UISlider) { if let p = player { p.currentTime = Double(sender.value) * p.duration }; updatePlayback() }
    private func clock(_ time: TimeInterval) -> String { let n = Int(max(0,time)); return String(format: "%d:%02d", n / 60, n % 60) }
    private func updatePlayback() {
        guard let p = player else { status.text = Studio.t("Audio unavailable", "Аудио недоступно"); return }
        status.text = "\(clock(p.currentTime)) / \(clock(p.duration))"
        if !slider.isTracking { slider.value = Float(p.currentTime / max(1,p.duration)) }
        playButton.setTitle(p.isPlaying ? Studio.t("Pause", "Пауза") : Studio.t("Play audio", "Воспроизвести"), for: .normal)
    }
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) { timer?.invalidate(); timer = nil; player.currentTime = 0; updatePlayback() }
    override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); player?.pause(); timer?.invalidate(); timer = nil; updatePlayback() }
    deinit { timer?.invalidate() }
    @objc private func completeLesson() { LessonCatalog.mark(lesson.id); navigationController?.popViewController(animated: true) }
}
