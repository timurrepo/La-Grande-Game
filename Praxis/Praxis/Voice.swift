import UIKit
import AVFoundation
import Speech

struct VoiceClip: Codable { let id: UUID; let date: Date; let duration: Double; var transcript: String }
enum VoiceFiles {
    static var key: String { "praxis.voice.clips." + (Accounts.shared.current?.email ?? "none") }
    static var clips: [VoiceClip] {
        get { guard let data = UserDefaults.standard.data(forKey:key) else { return [] }; return (try? JSONDecoder().decode([VoiceClip].self,from:data)) ?? [] }
        set { if let data = try? JSONEncoder().encode(newValue) { UserDefaults.standard.set(data,forKey:key) } }
    }
    static func directory() throws -> URL {
        let base = try FileManager.default.url(for:.applicationSupportDirectory,in:.userDomainMask,appropriateFor:nil,create:true)
        // Use an encoded identifier (no path separators), not the raw email.
        let id = Data((Accounts.shared.current?.email ?? "none").utf8).base64EncodedString().replacingOccurrences(of:"/",with:"_")
        var folder = base.appendingPathComponent("PraxisVoice",isDirectory:true).appendingPathComponent(id,isDirectory:true)
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true,attributes:[.protectionKey:FileProtectionType.completeUntilFirstUserAuthentication])
        var flags = URLResourceValues(); flags.isExcludedFromBackup = true; try folder.setResourceValues(flags); return folder
    }
    static func url(_ id: UUID) throws -> URL { try directory().appendingPathComponent(id.uuidString).appendingPathExtension("m4a") }
    static func delete(_ id: UUID) throws { let file = try url(id); if FileManager.default.fileExists(atPath:file.path) { try FileManager.default.removeItem(at:file) }; clips.removeAll { $0.id == id } }
    static func erase() throws { let folder = try directory(); try FileManager.default.removeItem(at:folder); UserDefaults.standard.removeObject(forKey:key) }
}
final class VoiceStudioController: RefreshPage, AVAudioRecorderDelegate {
    private var recorder: AVAudioRecorder?; private var clipID: UUID?; private var timer: Timer?; private var elapsed: TimeInterval = 0
    private let clock = UILabel(); private let meter = UIProgressView(progressViewStyle:.default); private var recordButton: UIButton?; private var requesting = false; private var recordingKey: String?
    var onTranscript: ((String) -> Void)?
    override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); render() }
    private func render() {
        clear(); heading(Studio.t("Voice studio", "Голосовая студия")); detail(Studio.t("Record a practice answer. Listen back, or turn it into text.", "Запиши ответ, прослушай его или преобразуй в текст."))
        clock.font = .monospacedDigitSystemFont(ofSize:44,weight:.medium); clock.textColor = Theme.text; clock.text = "00:00"; clock.textAlignment = .center
        meter.progress = 0; meter.progressTintColor = Studio.teal
        stack.addArrangedSubview(Studio.card([clock, meter, Studio.text(Studio.t("AAC · 60-second recording limit", "AAC · до 60 секунд"),13,color:Theme.secondary)]))
        recordButton = action(Studio.t("Start recording", "Начать запись"),primary:true) { [weak self] in self?.toggle() }
        action(Studio.t("Voice settings  ›", "Настройки голоса  ›")) { [weak self] in self?.open(VoiceSettingsController()) }
        section(Studio.t("YOUR RECORDINGS", "ТВОИ ЗАПИСИ")); if VoiceFiles.clips.isEmpty { detail(Studio.t("No recordings yet.", "Записей пока нет.")) }
        for clip in VoiceFiles.clips.reversed() { action(DateFormatter.localizedString(from:clip.date,dateStyle:.medium,timeStyle:.short) + " · \(Int(clip.duration))s  ›") { [weak self] in guard let self = self, self.recorder == nil else { return }; let page = VoiceClipController(clip:clip); page.onTranscript = self.onTranscript; self.open(page) } }
    }
    private func toggle() {
        if let recorder = recorder { recorder.stop(); return }; guard !requesting else { return }; requesting = true
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] allowed in DispatchQueue.main.async { guard let self = self else { return }; self.requesting = false; guard self.viewIfLoaded?.window != nil, self.navigationController?.topViewController === self else { return }; guard allowed else { self.alert("Praxis Lab",Studio.t("Allow microphone access in Settings.","Разреши доступ к микрофону в настройках.")); return }; self.startRecording() } }
    }
    private func startRecording() {
        do { let id = UUID(); let path = try VoiceFiles.url(id); let session = AVAudioSession.sharedInstance(); try session.setCategory(.playAndRecord,mode:.default,options:[.defaultToSpeaker]); try session.setActive(true)
            let r = try AVAudioRecorder(url:path,settings:[AVFormatIDKey:kAudioFormatMPEG4AAC,AVSampleRateKey:44100,AVNumberOfChannelsKey:1,AVEncoderAudioQualityKey:AVAudioQuality.high.rawValue]); r.delegate = self; r.isMeteringEnabled = true; recorder = r; clipID = id; recordingKey = VoiceFiles.key; elapsed = 0
            guard r.record(forDuration:60) else { throw NSError(domain:"PraxisVoice",code:1,userInfo:[NSLocalizedDescriptionKey:"Unable to record audio."]) }; recordButton?.setTitle(Studio.t("Stop recording", "Остановить запись"),for:.normal)
            timer = Timer.scheduledTimer(withTimeInterval:0.1,repeats:true) { [weak self] _ in guard let self = self, let rec = self.recorder else { return }; rec.updateMeters(); self.elapsed = max(self.elapsed,rec.currentTime); self.clock.text = String(format:"%02d:%02d",Int(self.elapsed)/60,Int(self.elapsed)%60); self.meter.progress = Float(pow(10.0,Double(rec.averagePower(forChannel:0))/20.0)) }
        } catch { if let id = clipID, let path = try? VoiceFiles.url(id) { try? FileManager.default.removeItem(at:path) }; recorder = nil; clipID = nil; try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation); alert("Audio",error.localizedDescription) }
    }
    func audioRecorderDidFinishRecording(_ recorder:AVAudioRecorder,successfully flag:Bool) {
        timer?.invalidate(); timer = nil; let id = clipID; let owner = recordingKey; clipID = nil; recordingKey = nil; self.recorder = nil; try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation)
        if let id = id { if flag, let owner = owner, let audio = try? AVAudioPlayer(contentsOf:recorder.url), audio.duration > 0 { let defaults = UserDefaults.standard; var clips = defaults.data(forKey:owner).flatMap { try? JSONDecoder().decode([VoiceClip].self,from:$0) } ?? []; clips.append(VoiceClip(id:id,date:Date(),duration:audio.duration,transcript:"")); if let data = try? JSONEncoder().encode(clips) { defaults.set(data,forKey:owner) } } else { try? FileManager.default.removeItem(at:recorder.url) } }; if isViewLoaded, view.window != nil { render() }
    }
    override func viewWillDisappear(_ animated:Bool) { super.viewWillDisappear(animated); recorder?.stop(); timer?.invalidate(); timer = nil }
    deinit { recorder?.stop(); timer?.invalidate() }
}
final class VoiceClipController: RefreshPage, AVAudioPlayerDelegate {
    private var clip: VoiceClip; private var player: AVAudioPlayer?; private var task: SFSpeechRecognitionTask?; private var recognizer: SFSpeechRecognizer?; private var generation = UUID(); private var timer: Timer?
    private var textBox: UITextView!; private let status = UILabel(); private let progress = UISlider(); private var playButton: UIButton?; private var busy = false
    var onTranscript: ((String)->Void)?
    init(clip: VoiceClip) { self.clip = clip; super.init(nibName:nil,bundle:nil) }; required init?(coder:NSCoder){fatalError("Programmatic UI")}
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Recording", "Голосовая запись")); detail(DateFormatter.localizedString(from:clip.date,dateStyle:.long,timeStyle:.short)); status.numberOfLines = 0; status.textColor = Theme.secondary; status.text = String(format:"%.1f s · AAC",clip.duration); stack.addArrangedSubview(status); progress.minimumValue = 0; progress.maximumValue = Float(max(0.1,clip.duration)); progress.addTarget(self,action:#selector(seek),for:.valueChanged); stack.addArrangedSubview(progress)
        playButton = action(Studio.t("Play recording", "Прослушать"),primary:true) { [weak self] in self?.play() }
        action(Studio.t("Transcribe speech", "Распознать речь")) { [weak self] in self?.requestTranscription() }
        label(Studio.t("Transcript (editable)", "Текст (можно редактировать)"),style:.headline); textBox = editor(clip.transcript,hint:"Transcript")
        action(Studio.t("Save transcript", "Сохранить текст")) { [weak self] in self?.save() }
        action(Studio.t("Copy transcript", "Копировать текст")) { [weak self] in guard let self = self else { return }; UIPasteboard.general.string = self.textBox.text; self.status.text = Studio.t("Copied", "Скопировано") }
        if onTranscript != nil { action(Studio.t("Use transcript", "Вставить текст"),primary:true) { [weak self] in guard let self = self, !self.textBox.text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { return }; self.save(); self.onTranscript?(self.textBox.text); if let nav = self.navigationController, let conversation = nav.viewControllers.last(where:{$0 is ConversationController || $0 is MessageThreadController}) { nav.popToViewController(conversation,animated:true) } } }
        action(Studio.t("Delete recording", "Удалить запись")) { [weak self] in self?.confirm(Studio.t("Delete recording?", "Удалить запись?"),"") { [weak self] in guard let self = self else { return }; self.cancelRecognition(); self.player?.stop(); do { try VoiceFiles.delete(self.clip.id); self.navigationController?.popViewController(animated:true) } catch { self.alert("Audio",error.localizedDescription) } } }
    }
    private func save() { clip.transcript = String(textBox.text.prefix(20000)); if let i = VoiceFiles.clips.firstIndex(where:{$0.id == clip.id}) { VoiceFiles.clips[i] = clip }; status.text = Studio.t("Transcript saved locally", "Текст сохранён") }
    private func play() { do { if let p = player, p.isPlaying { p.pause(); timer?.invalidate(); timer = nil; updatePlayback(); return }; if player == nil { player = try AVAudioPlayer(contentsOf:VoiceFiles.url(clip.id)); player?.delegate = self; player?.currentTime = Double(progress.value) }; try AVAudioSession.sharedInstance().setCategory(.playback,mode:.spokenAudio,options:[]); try AVAudioSession.sharedInstance().setActive(true); guard player?.play() == true else { return }; timer?.invalidate(); timer = Timer.scheduledTimer(withTimeInterval:0.2,repeats:true) { [weak self] _ in self?.updatePlayback() }; updatePlayback() } catch { alert("Audio",error.localizedDescription) } }
    @objc private func seek() { player?.currentTime = Double(progress.value) }
    private func updatePlayback() { if let p = player, !progress.isTracking { progress.value = Float(p.currentTime) }; playButton?.setTitle(player?.isPlaying == true ? Studio.t("Pause", "Пауза") : Studio.t("Play recording", "Прослушать"),for:.normal) }
    func audioPlayerDidFinishPlaying(_ player:AVAudioPlayer,successfully flag:Bool) { timer?.invalidate(); timer = nil; player.currentTime = 0; updatePlayback() }
    private func requestTranscription() { guard !busy else { return }; let locale = Locale(identifier: Studio.ru ? "ru-RU":"en-US"); guard let recognizer = SFSpeechRecognizer(locale:locale), recognizer.isAvailable else { alert("Speech",Studio.t("Speech recognition is unavailable.","Распознавание сейчас недоступно.")); return }; self.recognizer = recognizer
        if #available(iOS 13.0,*), recognizer.supportsOnDeviceRecognition { authorize(local:true); return }
        let a = UIAlertController(title:Studio.t("Network recognition", "Сетевое распознавание"),message:Studio.t("Offline recognition is unavailable for this device or language. Apple may receive the recording for transcription. Continue?", "Офлайн-распознавание недоступно. Apple может получить запись для преобразования в текст. Продолжить?"),preferredStyle:.alert); a.addAction(UIAlertAction(title:Studio.t("Cancel", "Отмена"),style:.cancel)); a.addAction(UIAlertAction(title:Studio.t("Allow once", "Разрешить один раз"),style:.default) { [weak self] _ in self?.authorize(local:false) }); present(a,animated:true)
    }
    private func authorize(local:Bool) { busy = true; let token = UUID(); generation = token; SFSpeechRecognizer.requestAuthorization { [weak self] result in DispatchQueue.main.async { guard let self = self, self.generation == token else { return }; guard result == .authorized else { self.busy = false; self.status.text = Studio.t("Speech permission denied.","Нет разрешения на распознавание."); return }; self.recognize(local:local,token:token) } } }
    private func recognize(local:Bool,token:UUID) { do { let request = SFSpeechURLRecognitionRequest(url:try VoiceFiles.url(clip.id)); request.shouldReportPartialResults = true; if #available(iOS 13.0,*) { request.requiresOnDeviceRecognition = local }; status.text = Studio.t("Transcribing…", "Распознавание…"); task = recognizer?.recognitionTask(with:request) { [weak self] result,error in DispatchQueue.main.async { guard let self = self,self.generation == token else { return }; if let result = result { self.textBox.text = result.bestTranscription.formattedString }; if result?.isFinal == true { self.busy = false; self.task = nil; self.status.text = Studio.t("Review the transcript before saving.", "Проверь текст перед сохранением.") } else if let error = error { self.busy = false; self.task = nil; self.status.text = error.localizedDescription } } }; if task == nil { busy = false; status.text = "Speech unavailable" } } catch { busy = false; status.text = error.localizedDescription } }
    private func cancelRecognition() { generation = UUID(); task?.cancel(); task = nil; busy = false }
    override func viewWillDisappear(_ animated:Bool) { super.viewWillDisappear(animated); cancelRecognition(); player?.pause(); timer?.invalidate(); timer = nil; try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation) }
    deinit { task?.cancel(); timer?.invalidate(); player?.stop() }
}
final class VoiceSettingsController: RefreshPage {
    private let speech = AVSpeechSynthesizer()
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Audio & voice", "Аудио и голос")); detail(Studio.t("Choose an installed voice. Enhanced voices can be downloaded through iOS Settings.", "Выбери установленный голос. Улучшенные голоса можно загрузить в настройках iOS.")); let prefix = Studio.ru ? "ru":"en"; let key = "praxis.narration.voice." + (Studio.ru ? "ru-RU":"en-US"); let voices = AVSpeechSynthesisVoice.speechVoices().filter{$0.language.hasPrefix(prefix)}.sorted{$0.quality.rawValue > $1.quality.rawValue}; if voices.isEmpty { detail(Studio.t("No matching voices installed.", "Нет подходящих голосов.")) }; for voice in voices { action(voice.name + " · " + voice.language + (voice.quality == .default ? "" : " · Enhanced")) { [weak self] in guard let self = self else { return }; UserDefaults.standard.set(voice.identifier,forKey:key); self.speech.stopSpeaking(at:.immediate); let u = AVSpeechUtterance(string:Studio.t("Welcome to Praxis Lab. Practice makes progress.", "Добро пожаловать в Праксис Лаб. Практика помогает развиваться.")); u.voice = voice; u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9; self.speech.speak(u) } }; detail(Studio.t("Speech recognition is local when available; otherwise the app asks before using the network.", "Распознавание локальное, если доступно; иначе приложение спросит перед сетевой обработкой.")) }
    override func viewWillDisappear(_ animated:Bool) { super.viewWillDisappear(animated); speech.stopSpeaking(at:.immediate) }
}
