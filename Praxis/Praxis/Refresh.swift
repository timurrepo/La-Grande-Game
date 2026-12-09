import UIKit
import Foundation

// Per-account workspace data. No network or subscription authority in this prototype.
struct WorkspaceProfile: Codable {
    var name = ""; var role = ""; var company = ""; var bio = ""; var goal = 3
    var bookmarks: [Int] = []; var notes: [JournalEntry] = []
}
struct JournalEntry: Codable { var id = UUID(); var date = Date(); var text: String }
enum WorkspaceData {
    static var key: String { "praxis.workspace." + (Accounts.shared.current?.email ?? "none") }
    static var value: WorkspaceProfile {
        get { if let data = UserDefaults.standard.data(forKey: key), let p = try? JSONDecoder().decode(WorkspaceProfile.self, from: data) { return p }; var p = WorkspaceProfile(); p.name = Accounts.shared.current?.name ?? ""; return p }
        set { if let data = try? JSONEncoder().encode(newValue) { UserDefaults.standard.set(data, forKey: key) } }
    }
    static func update(_ edit: (inout WorkspaceProfile) -> Void) { var p = value; edit(&p); value = p }
}

// Closure-based native buttons. No SwiftUI or third-party UI framework.
private final class RouteButton: UIButton {
    private let action: () -> Void
    init(_ title: String, primary: Bool, action: @escaping () -> Void) {
        self.action = action; super.init(frame: .zero)
        setTitle(title, for: .normal); setTitleColor(primary ? .white : Theme.text, for: .normal)
        backgroundColor = primary ? PraxisDesign.slate : .clear
        titleLabel?.font = UIFontMetrics.default.scaledFont(for: .systemFont(ofSize: 16, weight: primary ? .semibold : .regular)); titleLabel?.adjustsFontForContentSizeCategory = true; titleLabel?.numberOfLines = 0; titleLabel?.textAlignment = .natural
        contentHorizontalAlignment = primary ? .center : .leading; contentEdgeInsets = UIEdgeInsets(top: 14, left: 16, bottom: 14, right: 16)
        layer.cornerRadius = 7; layer.borderWidth = 0; layer.borderColor = PraxisDesign.border.cgColor
        heightAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true
        addTarget(self, action: #selector(invoke), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError("Programmatic UI") }
    @objc private func invoke() { action() }
    override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.65 : 1 } }
}
class RefreshPage: StudioPage {
    @discardableResult func action(_ title: String, primary: Bool = false, _ handler: @escaping () -> Void) -> UIButton {
        let b = RouteButton(title, primary: primary, action: handler); stack.addArrangedSubview(b); return b
    }
    func open(_ page: UIViewController) { navigationController?.pushViewController(page, animated: true) }
    func section(_ title: String) { stack.addArrangedSubview(Studio.text(title, 13, .semibold, color: Studio.teal)) }
    func info(_ title: String, _ body: String) { stack.addArrangedSubview(Studio.card([Studio.text(title, 19, .semibold), Studio.text(body, 15, color: Theme.secondary)])) }
    func editor(_ value: String, hint: String) -> UITextView {
        let v = UITextView(); v.text = value; v.font = .systemFont(ofSize: 17); v.textColor = Theme.text; v.backgroundColor = Studio.panel; v.layer.cornerRadius = 12; v.layer.borderWidth = 1; v.layer.borderColor = PraxisDesign.border.cgColor; v.textContainerInset = UIEdgeInsets(top:12,left:12,bottom:12,right:12); v.accessibilityLabel = hint; v.heightAnchor.constraint(greaterThanOrEqualToConstant: 130).isActive = true; stack.addArrangedSubview(v); return v
    }
    func confirm(_ title: String, _ message: String, _ execute: @escaping () -> Void) {
        let a = UIAlertController(title: title, message: message, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: Studio.t("Cancel", "Отмена"), style: .cancel)); a.addAction(UIAlertAction(title: Studio.t("Confirm", "Подтвердить"), style: .destructive) { _ in execute() }); present(a, animated: true)
    }
}

final class ProfileController: RefreshPage {
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated); clear(); let p = WorkspaceData.value
        heading(Studio.t("Profile", "Профиль"))
        let initials = p.name.split(separator: " ").prefix(2).map { String($0.prefix(1)) }.joined().uppercased()
        let avatar = Studio.text(initials.isEmpty ? "P" : initials, 27, .semibold, color: .white); avatar.textAlignment = .center; avatar.backgroundColor = Studio.navy; avatar.layer.cornerRadius = 34; avatar.clipsToBounds = true; avatar.heightAnchor.constraint(equalToConstant: 68).isActive = true; avatar.widthAnchor.constraint(equalToConstant: 68).isActive = true
        let identity = Studio.group([Studio.text(p.name, 22, .semibold), Studio.text(p.role.isEmpty ? Studio.t("Add your professional role", "Добавь должность") : p.role, 15, color: Theme.secondary), Studio.text(Accounts.shared.current?.email ?? "", 13, color: Theme.secondary)], spacing: 5)
        identity.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let identityRow = Studio.group([avatar, identity], axis: .horizontal, spacing: 14); identityRow.alignment = .center
        stack.addArrangedSubview(Studio.card([identityRow, Studio.text(p.company, 14, color: Theme.secondary), Studio.text(Studio.t("Local account", "Локальный аккаунт"), 11, .medium, color: Studio.teal)]))
        row(Studio.t("Edit profile", "Редактировать профиль")) { [weak self] in self?.open(ProfileEditController()) }
        section(Studio.t("YOUR WORKSPACE", "РАБОЧЕЕ ПРОСТРАНСТВО"))
        row(Studio.t("Learning goals", "Цели обучения")) { [weak self] in self?.open(GoalsController()) }
        row(Studio.t("Saved lessons", "Сохранённые уроки")) { [weak self] in self?.open(SavedController()) }
        row(Studio.t("Reflection journal", "Дневник рефлексии")) { [weak self] in self?.open(JournalController()) }
        row(Studio.t("Voice studio", "Голосовая студия")) { [weak self] in self?.open(VoiceStudioController()) }
        section(Studio.t("ACCOUNT & APP", "АККАУНТ И ПРИЛОЖЕНИЕ"))
        row(Studio.t("Account & security", "Аккаунт и безопасность")) { [weak self] in self?.open(SecurityController()) }
        row(Studio.t("Settings", "Настройки")) { [weak self] in self?.open(SettingsController()) }
        row(Studio.t("Plans & add-ons", "Тарифы и дополнения")) { [weak self] in self?.open(StoreController()) }
        row(Studio.t("Help & support", "Помощь")) { [weak self] in self?.open(HelpController()) }
        row(Studio.t("Sign out", "Выйти")) { [weak self] in self?.confirm(Studio.t("Sign out?", "Выйти?"), Studio.t("Your local progress will be kept.", "Локальный прогресс сохранится.")) { [weak self] in Accounts.shared.logout(); self?.resetRoot() } }
    }
}
final class ProfileEditController: RefreshPage {
    override func viewDidLoad() {
        super.viewDidLoad(); heading(Studio.t("Edit profile", "Редактировать профиль")); let p = WorkspaceData.value
        let name = field(Studio.t("Display name", "Имя")); name.text = p.name
        let role = field(Studio.t("Role", "Должность")); role.text = p.role
        let company = field(Studio.t("Organisation", "Организация")); company.text = p.company
        label(Studio.t("About you", "О себе"), style: .headline); let bio = editor(p.bio, hint: "Bio")
        action(Studio.t("Save changes", "Сохранить"), primary: true) { [weak self] in
            let n = (name.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines); guard !n.isEmpty, n.count <= 100 else { self?.alert("Praxis Lab", Studio.t("Enter a name up to 100 characters.", "Укажи имя до 100 символов.")); return }
            WorkspaceData.update { $0.name = n; $0.role = String((role.text ?? "").prefix(100)); $0.company = String((company.text ?? "").prefix(100)); $0.bio = String(bio.text.prefix(2000)) }; if let account = Accounts.shared.current { Mailbox.shared.register(LabContact(id: account.email, name: n)) }; self?.navigationController?.popViewController(animated: true)
        }
    }
}
final class GoalsController: RefreshPage {
    override func viewDidLoad() {
        super.viewDidLoad(); heading(Studio.t("Learning goals", "Цели обучения")); detail(Studio.t("Set a weekly practice target.", "Установи недельную цель практики."))
        let control = UIStepper(); control.minimumValue = 1; control.maximumValue = 14; control.value = Double(WorkspaceData.value.goal); let count = Studio.text("\(Int(control.value))", 38, .bold, color: Studio.teal)
        let target = GoalTarget(control: control, label: count); self.target = target; control.addTarget(target, action: #selector(GoalTarget.changed), for: .valueChanged)
        stack.addArrangedSubview(Studio.card([count, Studio.text(Studio.t("Sessions per week", "Сессий в неделю")), control])); let weekly = PracticeHistory.records.filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .weekOfYear) }.count
        info(Studio.t("This week", "На этой неделе"), "\(weekly) " + Studio.t("completed sessions", "завершённых сессий"))
        action(Studio.t("Save goal", "Сохранить цель"), primary: true) { [weak self] in WorkspaceData.update { $0.goal = Int(control.value) }; self?.navigationController?.popViewController(animated: true) }
    }
    private var target: GoalTarget?
}
private final class GoalTarget: NSObject { let control: UIStepper; let label: UILabel; init(control: UIStepper, label: UILabel) { self.control = control; self.label = label }; @objc func changed() { label.text = "\(Int(control.value))" } }
final class SavedController: RefreshPage {
    override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); clear(); heading(Studio.t("Saved lessons", "Сохранённые уроки")); let saved = LessonCatalog.load().filter { WorkspaceData.value.bookmarks.contains($0.id) }; if saved.isEmpty { detail(Studio.t("Save a lesson from the library to find it here.", "Сохрани урок из библиотеки, чтобы найти его здесь.")) }; for lesson in saved { action(lesson.title + "  ›") { [weak self] in self?.open(LessonController(lesson: lesson)) } } }
}
final class JournalController: RefreshPage {
    override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); clear(); heading(Studio.t("Reflection journal", "Дневник рефлексии")); detail(Studio.t("Private notes saved on this device.", "Личные заметки на этом устройстве.")); action(Studio.t("New reflection", "Новая заметка"), primary: true) { [weak self] in self?.open(JournalEditController(entry: nil)) }; for item in WorkspaceData.value.notes.reversed() { action(DateFormatter.localizedString(from: item.date, dateStyle: .medium, timeStyle: .short) + "\n" + String(item.text.prefix(100))) { [weak self] in self?.open(JournalEditController(entry: item)) } } }
}
final class JournalEditController: RefreshPage {
    let entry: JournalEntry?; init(entry: JournalEntry?) { self.entry = entry; super.init(nibName: nil, bundle: nil) }; required init?(coder: NSCoder) { fatalError("Programmatic UI") }
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Reflection", "Рефлексия")); detail(Studio.t("What worked? What would you try next time?", "Что получилось? Что изменишь в следующий раз?")); let body = editor(entry?.text ?? "", hint: "Reflection")
        action(Studio.t("Save reflection", "Сохранить"), primary: true) { [weak self] in guard let self = self else { return }; let text = body.text.trimmingCharacters(in: .whitespacesAndNewlines); guard !text.isEmpty else { return }; var item = self.entry ?? JournalEntry(text: ""); item.text = String(text.prefix(10000)); WorkspaceData.update { p in if let i = p.notes.firstIndex(where: { $0.id == item.id }) { p.notes[i] = item } else { p.notes.append(item) } }; self.navigationController?.popViewController(animated: true) }
        if let entry = entry { action(Studio.t("Delete reflection", "Удалить заметку")) { [weak self] in self?.confirm(Studio.t("Delete note?", "Удалить заметку?"), "") { [weak self] in WorkspaceData.update { $0.notes.removeAll { $0.id == entry.id } }; self?.navigationController?.popViewController(animated: true) } } }
    }
}
final class SecurityController: RefreshPage {
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Account & security", "Аккаунт и безопасность")); info(Studio.t("Email", "Почта"), Accounts.shared.current?.email ?? ""); row(Studio.t("Sessions", "Сессии")) { [weak self] in self?.open(LocalSessionsController()) }; detail(Studio.t("Your password verifier is stored in Keychain. Email is a local identifier, not a verified address.", "Хеш пароля хранится в Keychain. Email — локальный идентификатор, адрес не подтверждён.")); action(Studio.t("Change password", "Изменить пароль")) { [weak self] in self?.open(PasswordController()) }; action(Studio.t("Privacy & data", "Конфиденциальность и данные")) { [weak self] in self?.open(PrivacyController()) }; action(Studio.t("Delete local account", "Удалить локальный аккаунт")) { [weak self] in self?.open(DeleteAccountController()) } }
}
final class PasswordController: RefreshPage {
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Change password", "Изменить пароль")); let old = field(Studio.t("Current password", "Текущий пароль"), secure: true); let new = field(Studio.t("New password", "Новый пароль"), secure: true); let repeatField = field(Studio.t("Repeat new password", "Повтори пароль"), secure: true); action(Studio.t("Update password", "Обновить пароль"), primary: true) { [weak self] in guard let pass = new.text, pass.count >= 8, pass == repeatField.text else { self?.alert("Praxis Lab", Studio.t("Use 8+ matching characters.", "Введи совпадающие пароли от 8 символов.")); return }; do { try Accounts.shared.changePassword(old: old.text ?? "", new: pass); self?.navigationController?.popViewController(animated: true) } catch { self?.alert("Praxis Lab", error.localizedDescription) } } }
}
final class DeleteAccountController: RefreshPage {
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Delete local account", "Удаление аккаунта")); detail(Studio.t("This removes your account, practice history, journal, saved lessons and recordings on this device. This cannot be undone.", "Будут удалены аккаунт, история, заметки, сохранённые уроки и записи на этом устройстве. Восстановление невозможно.")); let password = field(Studio.t("Confirm password", "Подтверди пароль"), secure: true); action(Studio.t("Delete permanently", "Удалить навсегда")) { [weak self] in self?.confirm(Studio.t("Delete account?", "Удалить аккаунт?"), Studio.t("This is permanent.", "Это необратимо.")) { [weak self] in do { try Accounts.shared.deleteCurrent(password: password.text ?? ""); self?.resetRoot() } catch { self?.alert("Praxis Lab", error.localizedDescription) } } } }
}
final class SettingsController: RefreshPage {
    override func viewDidLoad() {
        super.viewDidLoad(); heading(Studio.t("Settings", "Настройки")); section(Studio.t("APPEARANCE", "ОФОРМЛЕНИЕ"))
        for (i,n) in [Studio.t("System", "Системная"), Studio.t("Light", "Светлая"), Studio.t("Dark", "Тёмная")].enumerated() { action((UserDefaults.standard.integer(forKey:"praxis.theme") == i ? "✓  " : "") + n) { [weak self] in UserDefaults.standard.set(i, forKey: "praxis.theme"); self?.resetRoot() } }
        section(Studio.t("LANGUAGE", "ЯЗЫК")); for (code,name) in [("en","English"),("ru","Русский")] { action(((Studio.ru ? "ru":"en") == code ? "✓  " : "") + name) { [weak self] in UserDefaults.standard.set(code, forKey: "praxis.language"); self?.resetRoot() } }
        section(Studio.t("SERVICES", "СЕРВИСЫ")); action(Studio.t("Audio & voice  ›", "Аудио и голос  ›")) { [weak self] in self?.open(VoiceSettingsController()) }; action(Studio.t("Privacy & data  ›", "Конфиденциальность  ›")) { [weak self] in self?.open(PrivacyController()) }; action(Studio.t("About Praxis Lab  ›", "О приложении  ›")) { [weak self] in self?.open(AboutController()) }
    }
}
final class PrivacyController: RefreshPage {
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Privacy & data", "Конфиденциальность")); info(Studio.t("Local storage", "Локальное хранение"), Studio.t("Profiles, learning activity and reflections are stored on this device. Voice recordings are saved in the app sandbox, excluded from backup. Use fictional workplace details.", "Профили, активность и рефлексия хранятся на устройстве. Голосовые записи — в контейнере приложения, исключены из резервных копий. Используй вымышленные рабочие данные.")); info(Studio.t("Speech recognition", "Распознавание речи"), Studio.t("The app uses Apple Speech. Local processing is required when selected and available. Network recognition may send speech to Apple and needs explicit approval.", "Используется Apple Speech. При выборе локального режима и его доступности обработка только на устройстве. Сетевая обработка может передавать речь Apple и требует отдельного согласия.")); info(Studio.t("Cloud services", "Облако"), Studio.t("Messages are stored locally; other test accounts on this device can receive personal messages. Google, Claude and payments are not connected.", "Переписка хранится локально; другие тестовые аккаунты на устройстве могут получать личные сообщения. Google, Claude и платежи не подключены.")); action(Studio.t("Clear learning activity", "Очистить учебную историю")) { [weak self] in self?.confirm(Studio.t("Clear activity?", "Очистить историю?"), Studio.t("Account and journal are retained.", "Аккаунт и заметки сохранятся.")) { [weak self] in UserDefaults.standard.removeObject(forKey: PracticeHistory.key); UserDefaults.standard.removeObject(forKey: LessonCatalog.key); self?.alert("Praxis Lab", Studio.t("Activity cleared.", "История очищена.")) } } }
}
final class AboutController: RefreshPage {
    override func viewDidLoad() { super.viewDidLoad(); heading("Praxis Lab"); info("K&D Praxis", "From Knowledge to Performance."); info(Studio.t("Version", "Версия"), "\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.1") Alpha (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "6"))"); info(Studio.t("Technical configuration", "Техническая конфигурация"), "Swift · UIKit · Praxis UI\nARM64 · iOS 18.5 SDK (target)\niOS 12.0+ (experimental)\nPraxis · \(Bundle.main.bundleIdentifier ?? "")"); detail("© 2026 K&D Praxis · Internal prototype") }
}
final class HelpController: RefreshPage {
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Help & support", "Помощь")); info(Studio.t("How do I practice?", "Как тренироваться?"), Studio.t("Choose a scenario, read the brief, then send up to five demo replies. The session is saved when you finish.", "Выбери сценарий, прочитай вводную, отправь до пяти демо-реплик. При завершении сохраняется история.")); info(Studio.t("Can I use voice offline?", "Голос работает офлайн?"), Studio.t("Recording and installed narration voices work offline. Speech recognition depends on device and language.", "Запись и установленные голоса работают офлайн. Распознавание зависит от устройства и языка.")); action(Studio.t("Voice studio", "Голосовая студия")) { [weak self] in self?.open(VoiceStudioController()) }; action(Studio.t("About", "О приложении")) { [weak self] in self?.open(AboutController()) } }
}
final class StoreController: RefreshPage {
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Plans & add-ons", "Тарифы и дополнения")); detail(Studio.t("Product preview · no real charges or purchases.", "Предпросмотр продукта · без реальных покупок.")); info("Free prototype", Studio.t("Offline library, local account and demo practice.", "Офлайн-библиотека, локальный аккаунт, демо-тренировки.")); for (title,desc) in [("Feedback Lab+", Studio.t("Detailed AI feedback and examples.", "Подробная AI-обратная связь и примеры.")), ("Conflict Lab",Studio.t("Advanced de-escalation scenarios.","Продвинутые сценарии деэскалации.")), ("Executive Lab",Studio.t("Briefings and stakeholder communication.","Брифинги и коммуникация с руководством."))] { action(title + "  ›") { [weak self] in self?.open(AddOnController(name: title, description: desc)) } } }
}
final class AddOnController: RefreshPage {
    let name: String; let descriptionText: String; init(name: String, description: String) { self.name = name; descriptionText = description; super.init(nibName:nil,bundle:nil) }; required init?(coder:NSCoder){fatalError("Programmatic UI")}
    override func viewDidLoad() { super.viewDidLoad(); heading(name); info(Studio.t("Planned content", "Запланированный контент"), descriptionText); detail(Studio.t("This add-on is a preview. Pricing, entitlement verification and checkout are not available.", "Это предпросмотр. Цена, проверка прав и оплата ещё не реализованы.")) }
}
final class HistoryDetailController: RefreshPage {
    let record: PracticeRecord; init(record: PracticeRecord) { self.record = record; super.init(nibName:nil,bundle:nil) }; required init?(coder:NSCoder){fatalError("Programmatic UI")}
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Session details", "Детали сессии")); info(PracticeController.names.indices.contains(record.scenario) ? PracticeController.names[record.scenario] : "Practice", DateFormatter.localizedString(from:record.date,dateStyle:.long,timeStyle:.short)); info(Studio.t("Replies sent", "Отправлено реплик"), "\(record.turns)"); if let duration = record.duration { info(Studio.t("Duration", "Длительность"), String(format:"%d:%02d",Int(duration)/60,Int(duration)%60)) }; if let exchanges = record.exchanges { section(Studio.t("TRANSCRIPT", "ДИАЛОГ")); for exchange in exchanges { info(exchange.user ? Studio.t("You","Ты") : "Alex",exchange.text) } }; detail(Studio.t("Scripted demo. No AI competency rating.", "Демо по сценарию. Без AI-оценки компетенций.")); action(Studio.t("Write reflection", "Написать рефлексию")) { [weak self] in self?.open(JournalEditController(entry:nil)) } }
}
final class SearchController: RefreshPage, UITextFieldDelegate {
    private let results = UIStackView()
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("Find a lesson", "Поиск уроков")); let input = field(Studio.t("Search by topic", "Поиск по теме")); input.addTarget(self, action:#selector(search(_:)), for:.editingChanged); input.returnKeyType = .search; input.delegate = self; results.axis = .vertical; results.spacing = 10; stack.addArrangedSubview(results); search(input) }
    @objc private func search(_ field: UITextField) { for v in results.arrangedSubviews { results.removeArrangedSubview(v); v.removeFromSuperview() }; let q = (field.text ?? "").trimmingCharacters(in:.whitespacesAndNewlines); let lessons = LessonCatalog.load().filter { q.isEmpty || ($0.titleEN + " " + $0.titleRU + " " + $0.transcript).localizedCaseInsensitiveContains(q) }; if lessons.isEmpty { results.addArrangedSubview(Studio.text(Studio.t("No results", "Ничего не найдено"))) }; for lesson in lessons { results.addArrangedSubview(RouteButton(lesson.title,primary:false) { [weak self] in self?.open(LessonController(lesson:lesson)) }) } }
    func textFieldShouldReturn(_ textField:UITextField)->Bool { textField.resignFirstResponder(); return true }
}
