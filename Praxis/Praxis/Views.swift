import UIKit
import AVFoundation

enum Theme {
    static let ink = PraxisDesign.midnight
    static var background: UIColor { PraxisDesign.canvas }
    static var text: UIColor { PraxisDesign.text }
    static var secondary: UIColor { PraxisDesign.muted }
    static var accent: UIColor { PraxisDesign.accent }
}
class PageController: UIViewController {
    let stack = UIStackView()
    private let scroll = UIScrollView()
    private let content = UIView()
    private var headerLeading: NSLayoutConstraint!
    private var headerTrailing: NSLayoutConstraint!
    private var pageLeading: NSLayoutConstraint!
    private var pageTrailing: NSLayoutConstraint!
    private let pageInset: CGFloat = 20
    private let maximumPageWidth: CGFloat = 640

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        let safe = view.safeAreaLayoutGuide
        let header = PraxisHeader(back: navigationController != nil && navigationController?.viewControllers.first !== self, target: self, action: #selector(goBack))
        header.translatesAutoresizingMaskIntoConstraints = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.keyboardDismissMode = .interactive
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.alwaysBounceVertical = true
        scroll.showsHorizontalScrollIndicator = false
        content.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .fill
        stack.distribution = .fill
        stack.spacing = 12
        view.addSubview(header)
        view.addSubview(scroll)
        scroll.addSubview(content)
        content.addSubview(stack)

        // The scrolling content must have the exact viewport width.
        // Never let intrinsic label widths or optional constraints choose it.
        headerLeading = header.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: pageInset)
        headerTrailing = header.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -pageInset)
        pageLeading = stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: pageInset)
        pageTrailing = stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -pageInset)
        NSLayoutConstraint.activate([
            headerLeading, headerTrailing,
            header.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            scroll.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 8),
            scroll.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            content.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            content.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            pageLeading, pageTrailing,
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 14),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -32)
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(keyboard(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        // On iPhone use the full safe width minus margins; on iPad keep a readable column.
        // Recalculate on rotation and split-view resizing, not from UIScreen.main.
        let width = view.bounds.width - view.safeAreaInsets.left - view.safeAreaInsets.right
        guard width > 0, pageLeading != nil else { return }
        let inset = min(max(pageInset, (width - maximumPageWidth) / 2), width / 4)
        if abs(pageLeading.constant - inset) > 0.5 {
            pageLeading.constant = inset
            pageTrailing.constant = -inset
            headerLeading.constant = inset
            headerTrailing.constant = -inset
        }
    }

    #if DEBUG
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Opt-in diagnostics from the Xcode scheme: -PraxisLayoutDiagnostics YES.
        guard UserDefaults.standard.bool(forKey: "PraxisLayoutDiagnostics"),
              scroll.bounds.width > 100, !stack.arrangedSubviews.isEmpty else { return }
        let expected = scroll.bounds.width - pageLeading.constant + pageTrailing.constant
        if abs(stack.bounds.width - expected) > 1 || abs(content.bounds.width - scroll.bounds.width) > 1 {
            NSLog("Praxis layout mismatch: %@ viewport=%.1f content=%.1f stack=%.1f expected=%.1f", String(describing: type(of: self)), scroll.bounds.width, content.bounds.width, stack.bounds.width, expected)
        }
    }
    #endif

    @objc private func keyboard(_ note: Notification) {
        guard isViewLoaded, view.window != nil,
              navigationController == nil || navigationController?.topViewController === self,
              let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let local = view.convert(frame, from: nil)
        let intersection = scroll.frame.intersection(local)
        let overlap = !intersection.isNull && local.maxY >= scroll.frame.maxY - 1 ? intersection.height : 0
        scroll.contentInset.bottom = overlap
        if #available(iOS 13, *) { scroll.verticalScrollIndicatorInsets.bottom = overlap }
        else { scroll.scrollIndicatorInsets = UIEdgeInsets(top: 0, left: 0, bottom: overlap, right: 0) }
        if overlap > 0, let field = focusedView(in: stack) {
            scroll.scrollRectToVisible(field.convert(field.bounds, to: scroll).insetBy(dx: 0, dy: -16), animated: true)
        }
    }
    private func focusedView(in root: UIView) -> UIView? {
        if root.isFirstResponder { return root }
        for child in root.subviews { if let found = focusedView(in: child) { return found } }
        return nil
    }
    @objc private func goBack() { navigationController?.popViewController(animated: true) }
    func switchTab(_ index: Int) { var node: UIViewController? = self; while let current = node { if let tabs = current as? WorkspaceTabs { tabs.selectTab(index); return }; node = current.parent } }
    deinit { NotificationCenter.default.removeObserver(self) }
    func label(_ text: String, style: UIFont.TextStyle = .body, secondary: Bool = false) {
        let l = UILabel(); l.text = text; l.font = UIFont.preferredFont(forTextStyle: style); l.adjustsFontForContentSizeCategory = true; l.numberOfLines = 0; l.textColor = secondary ? Theme.secondary : Theme.text; stack.addArrangedSubview(l)
    }
    func button(_ title: String, action: Selector, primary: Bool = false) {
        let b = PraxisButton(title, primary: primary); b.addTarget(self, action: action, for: .touchUpInside); stack.addArrangedSubview(b)
    }
    func field(_ title: String, secure: Bool = false, email: Bool = false) -> UITextField {
        label(title, style: .subheadline); let f = PraxisField(frame: .zero); f.borderStyle = .none; f.placeholder = title; f.attributedPlaceholder = NSAttributedString(string: title, attributes: [.foregroundColor: Theme.secondary]); f.font = UIFont.preferredFont(forTextStyle: .body); f.adjustsFontForContentSizeCategory = true; f.isSecureTextEntry = secure; f.autocorrectionType = .no; f.autocapitalizationType = email || secure ? .none : .words; f.keyboardType = email ? .emailAddress : .default; f.heightAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true; stack.addArrangedSubview(f); return f
    }
    func alert(_ title: String, _ message: String) { let a = UIAlertController(title: title, message: message, preferredStyle: .alert); a.addAction(UIAlertAction(title: "OK", style: .default)); present(a, animated: true) }
    func resetRoot() { (UIApplication.shared.delegate as? AppDelegate)?.showRoot() }
}
final class WelcomeController: PageController {
    override func viewDidLoad() {
        super.viewDidLoad(); let mark = UIImageView(image: UIImage(named:"PraxisMark")); mark.contentMode = .scaleAspectFit; mark.heightAnchor.constraint(equalToConstant:100).isActive = true; stack.addArrangedSubview(mark); label("K&D PRAXIS", style: .caption1, secondary: true); label("Praxis Lab", style: .largeTitle); label(Studio.t("Practice for the conversations that matter.", "Практика для важных разговоров."), style: .title2); label(Studio.t("Build professional skills through realistic workplace scenarios.", "Развивай профессиональные навыки в реалистичных рабочих ситуациях."), secondary: true); stack.setCustomSpacing(40, after: stack.arrangedSubviews.last!); button(Studio.t("Create account", "Создать аккаунт"), action: #selector(register), primary: true); button(Studio.t("Sign in", "Войти"), action: #selector(login)); button(Studio.t("Русский", "English"), action: #selector(toggleLanguage)); label("K&D Praxis · 0.1.1 Alpha", style: .footnote, secondary: true)
    }
    @objc private func toggleLanguage() { UserDefaults.standard.set(Studio.ru ? "en" : "ru", forKey: "praxis.language"); resetRoot() }
    @objc private func register() { navigationController?.pushViewController(AuthController(register: true), animated: true) }
    @objc private func login() { navigationController?.pushViewController(AuthController(register: false), animated: true) }
}
final class AuthController: PageController {
    let registering: Bool; var nameField: UITextField?; var emailField: UITextField!; var passwordField: UITextField!
    init(register: Bool) { registering = register; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError("Programmatic UI") }
    override func viewDidLoad() {
        super.viewDidLoad(); label(registering ? Studio.t("Create your account", "Создать аккаунт") : Studio.t("Welcome back", "С возвращением"), style: .largeTitle); label(Studio.t("This test account is stored on this device only. Use fictional details.", "Тестовый аккаунт хранится на этом устройстве. Используй вымышленные данные."), secondary: true)
        if registering { nameField = field(Studio.t("Full name", "Имя и фамилия")); nameField?.textContentType = .name }
        emailField = field(Studio.t("Email", "Электронная почта"), email: true); emailField.textContentType = .emailAddress
        passwordField = field(Studio.t("Password", "Пароль"), secure: true); passwordField.textContentType = registering ? .newPassword : .password
        if registering { label(Studio.t("At least 8 characters.", "Не менее 8 символов."), style: .footnote, secondary: true) }
        button(registering ? Studio.t("Create account", "Создать аккаунт") : Studio.t("Sign in", "Войти"), action: #selector(submit), primary: true); button(Studio.t("Continue with Google", "Войти через Google"), action: #selector(google)); label(Studio.t("Google sign-in is not connected in this build.", "Вход через Google пока не подключён."), style: .footnote, secondary: true)
    }
    @objc private func google() { alert("Google Sign-In", Studio.t("Not connected in this prototype. A Google OAuth client is required.", "В прототипе не подключён. Нужна настройка Google OAuth.")) }
    @objc private func submit() {
        view.endEditing(true); let email = (emailField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines); let password = passwordField.text ?? ""; let name = (nameField?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard email.range(of: "^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$", options: .regularExpression) != nil, password.count >= 8, !registering || !name.isEmpty else { alert(Studio.t("Check your details", "Проверь данные"), Studio.t("Enter a valid email, a password of at least 8 characters and, for registration, your name.", "Введи корректный email, пароль не менее 8 символов и имя при регистрации.")); return }
        do { if registering { try Accounts.shared.register(name: name, email: email, password: password) } else { try Accounts.shared.login(email: email, password: password) }; resetRoot() } catch { alert(Studio.t("Unable to continue", "Не удалось продолжить"), error.localizedDescription) }
    }
}

// Workspace palette and localized strings. All content uses native UIKit.
enum Studio {
    static var ru: Bool { UserDefaults.standard.string(forKey: "praxis.language") == "ru" }
    static func t(_ en: String, _ ru: String) -> String { self.ru ? ru : en }
    static let navy = UIColor(red: 0.09, green: 0.17, blue: 0.25, alpha: 1)
    static let gold = UIColor(red: 0.83, green: 0.74, blue: 0.55, alpha: 1)
    static var teal: UIColor { PraxisDesign.accent }
    static var panel: UIColor { PraxisDesign.surface }
    static func text(_ value: String, _ size: CGFloat = 16, _ weight: UIFont.Weight = .regular, color: UIColor = Theme.text) -> UILabel {
        let l = UILabel(); l.text = value; l.font = UIFontMetrics.default.scaledFont(for: .systemFont(ofSize: size, weight: weight)); l.adjustsFontForContentSizeCategory = true; l.textColor = color; l.numberOfLines = 0; return l
    }
    static func group(_ views: [UIView], axis: NSLayoutConstraint.Axis = .vertical, spacing: CGFloat = 10) -> UIStackView {
        let s = UIStackView(arrangedSubviews: views); s.axis = axis; s.spacing = spacing; return s
    }
    static func card(_ views: [UIView], dark: Bool = false) -> UIStackView {
        let s = group(views); s.isLayoutMarginsRelativeArrangement = true; s.layoutMargins = dark ? UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 14) : UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0)
        // UIStackView has no background drawing on older iOS.
        let bg = PraxisSurface(branded: dark); bg.translatesAutoresizingMaskIntoConstraints = false; s.insertSubview(bg, at: 0)
        NSLayoutConstraint.activate([bg.leadingAnchor.constraint(equalTo: s.leadingAnchor),bg.trailingAnchor.constraint(equalTo: s.trailingAnchor),bg.topAnchor.constraint(equalTo: s.topAnchor),bg.bottomAnchor.constraint(equalTo: s.bottomAnchor)])
        return s
    }
    static func action(_ title: String, target: Any, selector: Selector, primary: Bool = false) -> UIButton {
        let b = PraxisButton(title, primary: primary); b.addTarget(target, action: selector, for: .touchUpInside); return b
    }
    static func icon(_ kind: Int) -> UIImage? {
        let r = UIGraphicsImageRenderer(size: CGSize(width: 26, height: 26))
        return r.image { _ in
            UIColor.black.setStroke(); let p = UIBezierPath(); p.lineWidth = 1.8; p.lineCapStyle = .round; p.lineJoinStyle = .round
            switch kind {
            case 0: p.move(to: CGPoint(x:3,y:12)); p.addLine(to: CGPoint(x:13,y:3)); p.addLine(to: CGPoint(x:23,y:12)); p.addLine(to: CGPoint(x:21,y:12)); p.addLine(to: CGPoint(x:21,y:23)); p.addLine(to: CGPoint(x:5,y:23)); p.addLine(to: CGPoint(x:5,y:12)); p.close()
            case 1: p.append(UIBezierPath(roundedRect: CGRect(x:3,y:4,width:20,height:15), cornerRadius:4)); p.move(to: CGPoint(x:8,y:19)); p.addLine(to: CGPoint(x:5,y:24)); p.addLine(to: CGPoint(x:14,y:19))
            case 2: for i in 0..<3 { let x = CGFloat(5+i*8); p.move(to: CGPoint(x:x,y:23)); p.addLine(to: CGPoint(x:x,y:CGFloat(17-i*6))) }
            case 3: p.append(UIBezierPath(roundedRect: CGRect(x:3,y:5,width:20,height:15), cornerRadius:2)); p.move(to: CGPoint(x:3,y:6)); p.addLine(to: CGPoint(x:13,y:14)); p.addLine(to: CGPoint(x:23,y:6))
            default: p.append(UIBezierPath(ovalIn: CGRect(x:8,y:3,width:10,height:10))); p.move(to: CGPoint(x:3,y:24)); p.addQuadCurve(to: CGPoint(x:23,y:24), controlPoint: CGPoint(x:13,y:5))
            }; p.stroke()
        }.withRenderingMode(.alwaysTemplate)
    }
}
struct PracticeExchange: Codable { let text: String; let user: Bool }
struct PracticeRecord: Codable { let scenario: Int; let date: Date; let turns: Int; var exchanges: [PracticeExchange]? = nil; var duration: Double? = nil; var difficulty: Int? = nil }
enum PracticeHistory {
    static var key: String { "praxis.history." + (Accounts.shared.current?.email ?? "none") }
    static var records: [PracticeRecord] { guard let d = UserDefaults.standard.data(forKey: key) else { return [] }; return (try? JSONDecoder().decode([PracticeRecord].self, from: d)) ?? [] }
    static func add(_ r: PracticeRecord) { if let d = try? JSONEncoder().encode(records + [r]) { UserDefaults.standard.set(d, forKey: key) } }
}
class StudioPage: PageController {
    override func viewDidLoad() { super.viewDidLoad(); navigationItem.title = "Praxis Lab"; stack.spacing = 12 }
    func heading(_ text: String) { stack.addArrangedSubview(Studio.text(text, 29, .semibold)) }
    func detail(_ text: String) { stack.addArrangedSubview(Studio.text(text, 16, color: Theme.secondary)) }
    func clear() { for v in stack.arrangedSubviews { stack.removeArrangedSubview(v); v.removeFromSuperview() } }
}
final class WorkspaceController: RefreshPage {
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated); clear()
        let name = WorkspaceData.value.name.split(separator: " ").first.map(String.init) ?? ""
        heading(Studio.t("Home", "Главная")); detail(Studio.t("Hello, \(name)", "Здравствуйте, \(name)"))
        let completed = LessonCatalog.completed.count; let sessions = PracticeHistory.records.count
        let summary = Studio.group([Studio.group([Studio.text("\(completed)", 27, .medium),Studio.text(Studio.t("Lessons", "Уроки"),13,color:Theme.secondary)],spacing:3),Studio.group([Studio.text("\(sessions)",27,.medium),Studio.text(Studio.t("Sessions", "Сессии"),13,color:Theme.secondary)],spacing:3)],axis:.horizontal,spacing:20); summary.distribution = .fillEqually;stack.addArrangedSubview(summary)
        section(Studio.t("LEARNING", "ОБУЧЕНИЕ"))
        row(Studio.t("Practice", "Тренажёры"),subtitle:Studio.t("Workplace scenarios", "Рабочие ситуации")) { [weak self] in self?.switchTab(1) }
        row(Studio.t("Library", "Библиотека"),subtitle:Studio.t("12 offline lessons", "12 офлайн-уроков")) { [weak self] in self?.open(LibraryController()) }
        row(Studio.t("Voice studio", "Голосовая студия"),subtitle:Studio.t("Record and review your answers", "Запись и разбор ответов")) { [weak self] in self?.open(VoiceStudioController()) }
        section(Studio.t("COMMUNICATION", "ОБЩЕНИЕ"))
        row(Studio.t("Praxis Assistant", "Ассистент Praxis"),subtitle:Studio.t("Offline preview", "Офлайн-демо"),avatar:"P") { [weak self] in self?.open(AssistantHomeController()) }
        let unread=Mailbox.shared.threads(Accounts.shared.current?.email ?? "none").reduce(0){$0+$1.unread}
        row(Studio.t("Messages", "Сообщения"),trailing:unread > 0 ? String(unread) : "›") { [weak self] in self?.switchTab(3) }
        section(Studio.t("PERSONAL", "ЛИЧНОЕ"))
        row(Studio.t("Learning goals", "Цели обучения")) { [weak self] in self?.open(GoalsController()) }
        row(Studio.t("Reflection journal", "Дневник")) { [weak self] in self?.open(JournalController()) }
        row(Studio.t("Plans & add-ons", "Дополнения")) { [weak self] in self?.open(StoreController()) }
    }
}
final class PracticeController: StudioPage {
    static var names: [String] { ScenarioCatalog.all.map { $0.title } }
    var initialScenario = 0; private var selected = 0; private let level = UISegmentedControl(items: [Studio.t("Basic","Базовый"),Studio.t("Medium","Средний"),Studio.t("Advanced","Сложный")]); private var choices: [UIButton] = []; private let brief = Studio.text("",16,color:Theme.secondary)
    override func viewDidLoad() { super.viewDidLoad(); selected = initialScenario; heading(Studio.t("Practice labs","Тренажёры")); detail(Studio.t("Configure your practice session","Настрой тренировочную сессию")); label(Studio.t("Choose a scenario","Выбери сценарий"),style:.headline)
        for (i,name) in Self.names.enumerated() { let b = Studio.action(name,target:self,selector:#selector(chooseScenario(_:))); b.tag = i; choices.append(b); stack.addArrangedSubview(b) }; stack.addArrangedSubview(Studio.card([Studio.text(Studio.t("Scenario brief","Вводная"),19,.semibold),brief])); updateChoices(); label(Studio.t("Difficulty","Уровень сложности"),style:.headline); level.selectedSegmentIndex = 1; stack.addArrangedSubview(level); stack.addArrangedSubview(Studio.card([Studio.text("Alex Morgan",20,.semibold),Studio.text(Studio.t("Scripted role-play partner · 5–10 min","Демо-собеседник · 5–10 мин"),14,color:Theme.secondary)])); button(Studio.t("Begin simulation","Начать симуляцию"),action:#selector(begin),primary:true); detail(Studio.t("Free demo. Paid feedback and AI are not connected.","Бесплатное демо. Платная обратная связь и ИИ не подключены.")) }
    private func updateChoices() { brief.text = ScenarioCatalog.all.indices.contains(selected) ? ScenarioCatalog.all[selected].brief : Studio.t("Scenarios unavailable","Сценарии недоступны"); for b in choices { b.setTitle((b.tag == selected ? "●  " : "○  ")+Self.names[b.tag],for:.normal); b.accessibilityTraits = b.tag == selected ? [.button,.selected] : .button } }
    @objc func chooseScenario(_ b:UIButton) { selected = b.tag; updateChoices() }
    @objc func begin() { guard ScenarioCatalog.all.indices.contains(selected) else { return }; navigationController?.pushViewController(ConversationController(scenario:selected,level:level.selectedSegmentIndex),animated:true) }
}
final class ConversationController: StudioPage {
    let scenario:Int; let level:Int; private var turns = 0; private let started = Date(); private var exchanges: [PracticeExchange] = []; private let transcript = UIStackView(); private let input = UITextView(); private var finished = false; private let speaker = AVSpeechSynthesizer(); private var lastReply = ""
    init(scenario:Int,level:Int) { self.scenario=scenario; self.level=level; super.init(nibName:nil,bundle:nil) }; required init?(coder:NSCoder) { fatalError("Programmatic UI") }
    override func viewDidLoad() { super.viewDidLoad(); heading("Alex Morgan"); detail(PracticeController.names[scenario]+" · "+[Studio.t("Basic","Базовый"),Studio.t("Medium","Средний"),Studio.t("Advanced","Сложный")][max(0,min(level,2))]); detail(Studio.t("Scripted demo — no AI","Демо по сценарию — без ИИ")); transcript.axis = .vertical; transcript.spacing=10; stack.addArrangedSubview(transcript); bubble(ScenarioCatalog.all[scenario].opener,mine:false); input.font = .systemFont(ofSize:17); input.backgroundColor = Studio.panel; input.textColor = Theme.text; input.layer.cornerRadius=10; input.heightAnchor.constraint(equalToConstant:100).isActive=true; input.accessibilityLabel=Studio.t("Your reply","Твой ответ"); stack.addArrangedSubview(input); button(Studio.t("Voice reply","Голосовой ответ"),action:#selector(voiceReply)); button(Studio.t("Read last reply aloud","Прослушать реплику"),action:#selector(readReply)); button(Studio.t("Send","Отправить"),action:#selector(send),primary:true); button(Studio.t("Finish session","Завершить"),action:#selector(finish)) }
    private func bubble(_ text:String,mine:Bool) { exchanges.append(PracticeExchange(text:text,user:mine)); if !mine { lastReply = text }; transcript.addArrangedSubview(Studio.card([Studio.text(mine ? Studio.t("You","Ты") : "Alex",12,.semibold,color:mine ? Studio.gold : Studio.teal),Studio.text(text,16,color:mine ? .white : Theme.text)],dark:mine)) }
    @objc private func voiceReply() { guard !finished else { return }; let page = VoiceStudioController(); page.onTranscript = { [weak self] value in self?.input.text = value }; navigationController?.pushViewController(page,animated:true) }
    @objc private func readReply() { speaker.stopSpeaking(at:.immediate); let u = AVSpeechUtterance(string:lastReply); u.voice = AVSpeechSynthesisVoice(language:Studio.ru ? "ru-RU":"en-US"); speaker.speak(u) }
    override func viewWillDisappear(_ animated:Bool) { super.viewWillDisappear(animated); speaker.stopSpeaking(at:.immediate) }
    @objc func send() { guard !finished else{return}; let value=input.text.trimmingCharacters(in:.whitespacesAndNewlines); guard !value.isEmpty else{return}; guard value.count <= 2000 else { alert("Praxis Lab",Studio.t("Keep replies under 2,000 characters.","Ответ должен быть до 2000 символов.")); return }; guard turns < 5 else { alert("Demo",Studio.t("Five demo replies reached.","Достигнут лимит пяти реплик демо."));return }; bubble(value,mine:true); input.text=""; turns+=1; bubble(ScenarioCatalog.all[scenario].response(turn:turns-1,level:level),mine:false); view.endEditing(true) }
    @objc func finish() { guard !finished else{return}; guard turns>0 else{alert("Demo",Studio.t("Send a reply first.","Сначала отправь ответ."));return}; finished=true; PracticeHistory.add(PracticeRecord(scenario:scenario,date:Date(),turns:turns,exchanges:exchanges,duration:Date().timeIntervalSince(started),difficulty:level)); navigationController?.pushViewController(SummaryController(turns:turns),animated:true) }
}
final class SummaryController: StudioPage {
    let turns:Int; init(turns:Int){self.turns=turns;super.init(nibName:nil,bundle:nil)};required init?(coder:NSCoder){fatalError("Programmatic UI")}
    override func viewDidLoad(){super.viewDidLoad();heading(Studio.t("Session complete","Сессия завершена"));stack.addArrangedSubview(Studio.card([Studio.text("\(turns)",36,.bold,color:Studio.teal),Studio.text(Studio.t("Replies sent","Отправлено реплик"))]));detail(Studio.t("Your session has been recorded. AI scoring is not available in this offline build.","Сессия сохранена. AI-оценка недоступна в офлайн-сборке."));label(Studio.t("Reflection","Рефлексия"),style:.title2);detail(Studio.t("Did you describe specific facts, listen to the employee and agree on a next step?","Назвал ли ты конкретные факты, выслушал сотрудника и согласовал следующий шаг?"));button(Studio.t("Done","Готово"),action:#selector(done),primary:true)}
    @objc func done(){let nav = navigationController; nav?.popToRootViewController(animated:false); if let root = nav?.viewControllers.first as? PageController { root.switchTab(2) }}
}
final class HistoryChart: UIView {
    var values:[Int]=[]
    override func draw(_ rect:CGRect){guard let ctx=UIGraphicsGetCurrentContext() else{return};let area=rect.insetBy(dx:28,dy:24);ctx.setStrokeColor(Theme.secondary.withAlphaComponent(0.3).cgColor);ctx.setLineWidth(1);for i in 0...5{let y=area.maxY-area.height*CGFloat(i)/5;ctx.move(to:CGPoint(x:area.minX,y:y));ctx.addLine(to:CGPoint(x:area.maxX,y:y));ctx.strokePath()};guard !values.isEmpty else{return};let pts=values.enumerated().map{i,v in CGPoint(x:area.minX+area.width*CGFloat(i)/CGFloat(max(1,values.count-1)),y:area.maxY-area.height*CGFloat(v)/5)};ctx.setStrokeColor(Studio.teal.cgColor);ctx.setFillColor(Studio.teal.cgColor);ctx.setLineWidth(2.5);ctx.addLines(between:pts);ctx.strokePath();for p in pts{ctx.fillEllipse(in:CGRect(x:p.x-4,y:p.y-4,width:8,height:8))}}
}
final class ProgressController: RefreshPage {
    override func viewWillAppear(_ animated:Bool){super.viewWillAppear(animated);clear();heading(Studio.t("My development","Моё развитие"));let records=PracticeHistory.records;detail(Studio.t("Local practice history","Локальная история практики"));stack.addArrangedSubview(Studio.card([Studio.text("\(records.count)",36,.bold,color:Studio.teal),Studio.text(Studio.t("Completed sessions","Завершённые сессии"))]));if records.isEmpty{detail(Studio.t("Complete your first practice to see your activity here.","Заверши первую тренировку, чтобы увидеть историю."))}else{label(Studio.t("Replies per session","Реплики за сессию"),style:.headline);let chart=HistoryChart();chart.backgroundColor=Studio.panel;chart.values=records.suffix(12).map{$0.turns};chart.heightAnchor.constraint(equalToConstant:190).isActive=true;stack.addArrangedSubview(chart);let f=DateFormatter();f.dateStyle = .medium;for record in records.reversed(){action((PracticeController.names.indices.contains(record.scenario) ? PracticeController.names[record.scenario] : "Feedback Lab") + "\n" + f.string(from:record.date)+" · \(record.turns) "+Studio.t("replies","реплик")) { [weak self] in self?.open(HistoryDetailController(record:record)) }}};detail(Studio.t("Competency scores will appear after AI assessment is connected.","Оценки компетенций появятся после подключения ИИ."))}
}
