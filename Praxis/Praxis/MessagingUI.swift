import UIKit
import AVFoundation

private var mailboxOwner: String { Accounts.shared.current?.email ?? "none" }
private func localTitle(_ en: String, _ ru: String) -> String { Studio.t(en, ru) }

// One compact row component for navigation, contacts and message previews.
final class PraxisRow: UIControl {
    private let handler: () -> Void
    init(_ title: String, subtitle: String? = nil, trailing: String = "›", avatar: String? = nil, action: @escaping () -> Void) {
        handler = action; super.init(frame: .zero)
        let main = Studio.text(title, 16, .medium); main.lineBreakMode = .byWordWrapping
        var labels: [UIView] = [main]
        if let subtitle = subtitle, !subtitle.isEmpty { let sub = Studio.text(subtitle, 13, color: Theme.secondary); sub.numberOfLines = 2; sub.lineBreakMode = .byTruncatingTail; labels.append(sub) }
        let body = Studio.group(labels, spacing: 4); body.setContentHuggingPriority(.defaultLow, for: .horizontal); var parts: [UIView] = []
        if let avatar = avatar {
            let mark = Studio.text(avatar, 15, .semibold, color: PraxisDesign.accent); mark.textAlignment = .center; mark.backgroundColor = PraxisDesign.accent.withAlphaComponent(0.12); mark.layer.cornerRadius = 19; mark.clipsToBounds = true; mark.widthAnchor.constraint(equalToConstant: 38).isActive = true; mark.heightAnchor.constraint(equalToConstant: 38).isActive = true; parts.append(mark)
        }
        parts.append(body)
        if !trailing.isEmpty { let end = Studio.text(trailing, 15, .medium, color: Theme.secondary); end.setContentHuggingPriority(.required, for: .horizontal); end.setContentCompressionResistancePriority(.required, for: .horizontal); end.numberOfLines = 1; parts.append(end) }
        let row = Studio.group(parts, axis: .horizontal, spacing: 12); row.alignment = .center; row.isUserInteractionEnabled = false; row.translatesAutoresizingMaskIntoConstraints = false; addSubview(row)
        let line = UIView(); line.backgroundColor = PraxisDesign.border; line.translatesAutoresizingMaskIntoConstraints = false; addSubview(line)
        NSLayoutConstraint.activate([heightAnchor.constraint(greaterThanOrEqualToConstant: 54),row.leadingAnchor.constraint(equalTo: leadingAnchor,constant: 2),row.trailingAnchor.constraint(equalTo: trailingAnchor,constant: -2),row.topAnchor.constraint(equalTo: topAnchor,constant: 9),row.bottomAnchor.constraint(equalTo: bottomAnchor,constant: -9),line.leadingAnchor.constraint(equalTo: body.leadingAnchor),line.trailingAnchor.constraint(equalTo: trailingAnchor),line.bottomAnchor.constraint(equalTo: bottomAnchor),line.heightAnchor.constraint(equalToConstant: 1 / UIScreen.main.scale)])
        isAccessibilityElement = true; accessibilityLabel = [title,subtitle,trailing == "›" ? nil : trailing].compactMap { $0 }.joined(separator: ", "); accessibilityTraits = .button; addTarget(self, action: #selector(invoke), for: .touchUpInside)
    }
    required init?(coder: NSCoder) { fatalError("Programmatic UI") }
    @objc private func invoke() { handler() }
    override var isHighlighted: Bool { didSet { backgroundColor = isHighlighted ? PraxisDesign.accent.withAlphaComponent(0.08) : .clear } }
}
extension RefreshPage {
    func row(_ title: String, subtitle: String? = nil, trailing: String = "›", avatar: String? = nil, _ handler: @escaping () -> Void) { stack.addArrangedSubview(PraxisRow(title,subtitle:subtitle,trailing:trailing,avatar:avatar,action:handler)) }
    func threadRow(_ thread: LabThread) {
        let name = thread.title; let preview = thread.messages.last?.text ?? Studio.t("No messages yet", "Нет сообщений")
        let avatar = thread.kind == .assistant ? "P" : String(name.prefix(2)).uppercased()
        row(name,subtitle: preview,trailing: thread.unread > 0 ? String(thread.unread) : "›",avatar:avatar) { [weak self] in self?.open(MessageThreadController(id:thread.id)) }
    }
}
final class InboxController: RefreshPage {
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated); clear(); heading(Studio.t("Messages", "Сообщения"))
        detail(Studio.t("Local preview · messages stay on this device.", "Локальный режим · сообщения остаются на устройстве."))
        row(Studio.t("New message", "Новое сообщение"),avatar:"+") { [weak self] in self?.open(ContactsController()) }
        row(Studio.t("Praxis Assistant", "Ассистент Praxis"),subtitle:Studio.t("Offline scripted assistant", "Офлайн-ассистент по правилам"),avatar:"P") { [weak self] in self?.open(AssistantHomeController()) }
        let threads = Mailbox.shared.threads(mailboxOwner).filter { !$0.archived && $0.kind != .assistant }
        section(Studio.t("INBOX", "ВХОДЯЩИЕ"))
        if threads.isEmpty { detail(Studio.t("No conversations. Start with a contact or a demo partner.", "Диалогов пока нет. Выбери контакт или демо-собеседника.")) }
        threads.forEach { threadRow($0) }
        row(Studio.t("Search messages", "Поиск сообщений")) { [weak self] in self?.open(MessageSearchController()) }
        row(Studio.t("Archived conversations", "Архив")) { [weak self] in self?.open(ArchivedChatsController()) }
    }
}
final class ContactsController: RefreshPage {
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated); clear(); heading(Studio.t("Contacts", "Контакты"))
        section(Studio.t("ON THIS DEVICE", "НА ЭТОМ УСТРОЙСТВЕ")); let contacts = Mailbox.shared.contacts.filter { $0.id != mailboxOwner }.sorted { $0.name < $1.name }
        if contacts.isEmpty { detail(Studio.t("Create another test account on this device to try personal messages.", "Создай другой тестовый аккаунт на этом устройстве, чтобы проверить личную переписку.")) }
        for c in contacts { row(c.name, subtitle:c.id, avatar:String(c.name.prefix(2)).uppercased()) { [weak self] in self?.open(ContactDetailController(contact:c,demo:false)) } }
        section(Studio.t("DEMO PARTNERS", "ДЕМО-СОБЕСЕДНИКИ"))
        for c in [LabContact(id:"npc:alex",name:"Alex Morgan"),LabContact(id:"npc:maya",name:"Maya Lee")] { row(c.name, subtitle:Studio.t("Fictional contact", "Вымышленный контакт"), avatar:String(c.name.prefix(2)).uppercased()) { [weak self] in self?.open(ContactDetailController(contact:c,demo:true)) } }
    }
}
final class ContactDetailController: RefreshPage {
    let contact: LabContact; let demo: Bool
    init(contact: LabContact, demo: Bool) { self.contact=contact;self.demo=demo;super.init(nibName:nil,bundle:nil) }; required init?(coder:NSCoder){fatalError("Programmatic UI")}
    override func viewDidLoad() { super.viewDidLoad(); heading(contact.name); detail(demo ? Studio.t("Fictional demo partner. Replies are scripted.", "Демо-собеседник. Ответы по сценарию.") : Studio.t("Local account · not an online profile", "Локальный аккаунт · не сетевой профиль")); if !demo { detail(contact.id) }; action(Studio.t("Send message", "Написать"),primary:true) { [weak self] in guard let self=self else{return}; let id=Mailbox.shared.start(mailboxOwner,kind:self.demo ? .demo : .personal,peer:self.contact.id,title:self.contact.name); self.open(MessageThreadController(id:id)) } }
}
final class AssistantHomeController: RefreshPage {
    override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); clear(); heading(Studio.t("Praxis Assistant", "Ассистент Praxis")); detail(Studio.t("Alpha · offline replies, not Claude.", "Alpha · офлайн-ответы, не Claude.")); action(Studio.t("New conversation", "Новый чат"),primary:true) { [weak self] in self?.open(NewAssistantController()) }; section(Studio.t("RECENT", "НЕДАВНИЕ")); let threads=Mailbox.shared.threads(mailboxOwner).filter{$0.kind == .assistant && !$0.archived}; if threads.isEmpty { detail(Studio.t("Your assistant chats will appear here.", "Здесь будут диалоги с ассистентом.")) }; threads.forEach{threadRow($0)}; row(Studio.t("About the assistant", "Об ассистенте")) { [weak self] in self?.open(AssistantInfoController()) } }
}
final class NewAssistantController: RefreshPage {
    override func viewDidLoad() { super.viewDidLoad(); heading(Studio.t("New conversation", "Новый диалог")); detail(Studio.t("Pick a topic or start without one.", "Выбери тему или начни свободный диалог.")); let topics=[Studio.t("General conversation","Свободный диалог"),Studio.t("Feedback","Обратная связь"),Studio.t("Conflict management","Управление конфликтом"),Studio.t("Delegation","Делегирование"),Studio.t("Goal setting","Постановка целей")]; for (i,topic) in topics.enumerated(){row(topic){[weak self] in let id=Mailbox.shared.start(mailboxOwner,kind:.assistant,peer:"assistant:local",title:topic); if i>0 { _=Mailbox.shared.send(mailboxOwner,thread:id,text:topic,russian:Studio.ru) }; self?.open(MessageThreadController(id:id)) }} }
}
final class AssistantInfoController: RefreshPage {
    override func viewDidLoad(){super.viewDidLoad();heading(Studio.t("About Praxis Assistant","Об ассистенте"));info(Studio.t("Alpha engine","Движок Alpha"),Studio.t("A local rule-based responder selects prompts about feedback, conflicts, delegation and goals. It is not a language model and does not evaluate your skills.","Локальный набор правил выбирает подсказки по обратной связи, конфликтам, делегированию и целям. Это не языковая модель и не оценка навыков."));info("Claude",Studio.t("Not connected. The production assistant will use a protected backend.","Не подключён. В рабочей версии ассистент будет обращаться к защищённому серверу."));row(Studio.t("Privacy & data","Конфиденциальность")){[weak self] in self?.open(PrivacyController())}}
}
final class ArchivedChatsController: RefreshPage {
    override func viewWillAppear(_ animated:Bool){super.viewWillAppear(animated);clear();heading(Studio.t("Archived","Архив"));let threads=Mailbox.shared.threads(mailboxOwner).filter{$0.archived};if threads.isEmpty{detail(Studio.t("No archived conversations.","Архив пуст."))};threads.forEach{threadRow($0)}}
}
final class MessageSearchController: RefreshPage {
    private let results=UIStackView()
    override func viewDidLoad(){super.viewDidLoad();heading(Studio.t("Search messages","Поиск сообщений"));let input=field(Studio.t("Name or message text","Имя или текст сообщения"));input.addTarget(self,action:#selector(search(_:)),for:.editingChanged);results.axis = .vertical;results.spacing=0;stack.addArrangedSubview(results);search(input)}
    @objc private func search(_ input:UITextField){results.arrangedSubviews.forEach{$0.removeFromSuperview()};let q=(input.text ?? "").trimmingCharacters(in:.whitespacesAndNewlines);let items=Mailbox.shared.threads(mailboxOwner).filter{q.isEmpty || $0.title.localizedCaseInsensitiveContains(q) || $0.messages.contains{$0.text.localizedCaseInsensitiveContains(q)}};if items.isEmpty{results.addArrangedSubview(Studio.text(Studio.t("No results","Ничего не найдено"),15,color:Theme.secondary))};for item in items{results.addArrangedSubview(PraxisRow(item.title,subtitle:item.messages.last?.text){[weak self] in self?.open(MessageThreadController(id:item.id))})}}
}
final class ChatOptionsController: RefreshPage {
    let id:String;init(id:String){self.id=id;super.init(nibName:nil,bundle:nil)};required init?(coder:NSCoder){fatalError("Programmatic UI")}
    override func viewWillAppear(_ animated:Bool){super.viewWillAppear(animated);clear();heading(Studio.t("Conversation details","О диалоге"));guard let t=Mailbox.shared.thread(mailboxOwner,id) else{return};detail(t.title);detail(t.kind == .personal ? Studio.t("Local personal conversation","Локальная личная переписка") : Studio.t("Scripted offline replies","Офлайн-ответы по правилам"));if t.kind == .assistant {row(Studio.t("Rename conversation","Переименовать")){[weak self] in self?.open(ChatRenameController(id:t.id))}};row(t.archived ? Studio.t("Unarchive","Вернуть из архива") : Studio.t("Archive","В архив")){[weak self] in Mailbox.shared.archive(mailboxOwner,t.id,!t.archived);self?.navigationController?.popToRootViewController(animated:true)};row(Studio.t("Delete conversation","Удалить диалог")){[weak self] in self?.confirm(Studio.t("Delete this conversation?","Удалить диалог?"),Studio.t("Only your local copy is removed.","Удалится только твоя локальная копия.")){[weak self] in Mailbox.shared.delete(mailboxOwner,t.id);self?.navigationController?.popToRootViewController(animated:true)}}}
}
final class ChatRenameController: RefreshPage {
    let id:String;init(id:String){self.id=id;super.init(nibName:nil,bundle:nil)};required init?(coder:NSCoder){fatalError("Programmatic UI")}
    override func viewDidLoad(){super.viewDidLoad();heading(Studio.t("Rename conversation","Название диалога"));let input=field(Studio.t("Title","Название"));input.text=Mailbox.shared.thread(mailboxOwner,id)?.title;action(Studio.t("Save","Сохранить"),primary:true){[weak self] in guard let self=self,let title=input.text,!title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else{return};Mailbox.shared.rename(mailboxOwner,self.id,title);self.navigationController?.popViewController(animated:true)}}
}

// A dedicated chat layout: fixed composer, scrollable transcript, custom title bar.
final class MessageThreadController: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextViewDelegate {
    private let id:String; private let table=UITableView(frame:.zero,style:.plain); private let input=UITextView(); private let sendButton=UIButton(type:.system); private let titleLabel=UILabel(); private let status=UILabel(); private let speaker=AVSpeechSynthesizer()
    private var messages:[LabMessage]=[]; private var bottom:NSLayoutConstraint!; private var inputHeight:NSLayoutConstraint!; private var thread:LabThread?
    init(id:String){self.id=id;super.init(nibName:nil,bundle:nil)};required init?(coder:NSCoder){fatalError("Programmatic UI")}
    override func viewDidLoad(){
        super.viewDidLoad();view.backgroundColor=PraxisDesign.surface
        let back=UIButton(type:.system);back.setTitle("‹",for:.normal);back.titleLabel?.font = .systemFont(ofSize:32);back.tintColor=Theme.text;back.accessibilityLabel=Studio.t("Back","Назад");back.addTarget(self,action:#selector(goBack),for:.touchUpInside);back.widthAnchor.constraint(equalToConstant:44).isActive=true
        titleLabel.font = .systemFont(ofSize:17,weight:.semibold);titleLabel.textColor=Theme.text;titleLabel.numberOfLines=1;status.font = .systemFont(ofSize:12);status.textColor=Theme.secondary
        let more=UIButton(type:.system);more.setTitle("•••",for:.normal);more.tintColor=Theme.text;more.accessibilityLabel=Studio.t("Conversation details","О диалоге");more.addTarget(self,action:#selector(options),for:.touchUpInside);more.widthAnchor.constraint(equalToConstant:44).isActive=true
        let bar=Studio.group([back,Studio.group([titleLabel,status],spacing:3),more],axis:.horizontal,spacing:8);bar.alignment = .center;bar.heightAnchor.constraint(greaterThanOrEqualToConstant:54).isActive=true
        let line=UIView();line.backgroundColor=PraxisDesign.border;line.heightAnchor.constraint(equalToConstant:1 / UIScreen.main.scale).isActive=true
        table.backgroundColor=PraxisDesign.canvas;table.separatorStyle = .none;table.dataSource=self;table.delegate=self;table.keyboardDismissMode = .interactive;table.rowHeight=UITableView.automaticDimension;table.estimatedRowHeight=70;table.allowsSelection=true
        table.register(MessageBubbleCell.self,forCellReuseIdentifier:"bubble")
        input.font = .systemFont(ofSize:16);input.textColor=Theme.text;input.backgroundColor=PraxisDesign.canvas;input.layer.cornerRadius=9;input.textContainerInset=UIEdgeInsets(top:10,left:8,bottom:10,right:8);input.delegate=self;input.accessibilityLabel=Studio.t("Message","Сообщение");inputHeight=input.heightAnchor.constraint(equalToConstant:44);inputHeight.isActive=true
        let voice=UIButton(type:.system);voice.setTitle(Studio.t("Voice","Голос"),for:.normal);voice.titleLabel?.font = .systemFont(ofSize:13,weight:.medium);voice.tintColor=PraxisDesign.accent;voice.addTarget(self,action:#selector(voiceInput),for:.touchUpInside);voice.widthAnchor.constraint(greaterThanOrEqualToConstant:44).isActive=true
        sendButton.setTitle(Studio.t("Send","Отпр."),for:.normal);sendButton.titleLabel?.font = .systemFont(ofSize:15,weight:.semibold);sendButton.tintColor=PraxisDesign.accent;sendButton.addTarget(self,action:#selector(send),for:.touchUpInside);sendButton.widthAnchor.constraint(greaterThanOrEqualToConstant:44).isActive=true;sendButton.isEnabled=false
        let composer=Studio.group([voice,input,sendButton],axis:.horizontal,spacing:8);composer.alignment = .bottom;composer.isLayoutMarginsRelativeArrangement=true;composer.layoutMargins=UIEdgeInsets(top:8,left:10,bottom:8,right:10)
        let column=Studio.group([bar,line,table,composer],spacing:0);column.translatesAutoresizingMaskIntoConstraints=false;view.addSubview(column);bottom=column.bottomAnchor.constraint(equalTo:view.safeAreaLayoutGuide.bottomAnchor)
        NSLayoutConstraint.activate([column.leadingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.leadingAnchor),column.trailingAnchor.constraint(equalTo:view.safeAreaLayoutGuide.trailingAnchor),column.topAnchor.constraint(equalTo:view.safeAreaLayoutGuide.topAnchor),bottom]);NotificationCenter.default.addObserver(self,selector:#selector(keyboard(_:)),name:UIResponder.keyboardWillChangeFrameNotification,object:nil)
    }
    override func viewWillAppear(_ animated:Bool){super.viewWillAppear(animated);reload()}
    override func viewWillDisappear(_ animated:Bool){super.viewWillDisappear(animated);view.endEditing(true);speaker.stopSpeaking(at:.immediate)}
    deinit{NotificationCenter.default.removeObserver(self)}
    private func reload(){Mailbox.shared.markRead(mailboxOwner,id);thread=Mailbox.shared.thread(mailboxOwner,id);messages=thread?.messages ?? [];titleLabel.text=thread?.title;status.text=thread?.kind == .personal ? Studio.t("On this device","На этом устройстве") : Studio.t("Offline demo · scripted","Офлайн-демо · по правилам");table.reloadData();table.layoutIfNeeded();scrollEnd()}
    private func scrollEnd(){if !messages.isEmpty{table.scrollToRow(at:IndexPath(row:messages.count-1,section:0),at:.bottom,animated:false)}}
    @objc private func goBack(){navigationController?.popViewController(animated:true)}
    @objc private func options(){navigationController?.pushViewController(ChatOptionsController(id:id),animated:true)}
    @objc private func voiceInput(){let page=VoiceStudioController();page.onTranscript={[weak self] text in self?.input.text=text; if let input=self?.input{self?.textViewDidChange(input)}};navigationController?.pushViewController(page,animated:true)}
    @objc private func send(){guard Mailbox.shared.send(mailboxOwner,thread:id,text:input.text ?? "",russian:Studio.ru) else{let a=UIAlertController(title:Studio.t("Message not sent","Сообщение не отправлено"),message:Studio.t("Check the contact and keep messages under 4,000 characters.","Проверь контакт и длину сообщения (до 4000 символов)."),preferredStyle:.alert);a.addAction(UIAlertAction(title:"OK",style:.default));present(a,animated:true);return};input.text="";textViewDidChange(input);reload()}
    func textViewDidChange(_ textView:UITextView){sendButton.isEnabled = !(textView.text ?? "").trimmingCharacters(in:.whitespacesAndNewlines).isEmpty;inputHeight.constant=min(112,max(44,input.sizeThatFits(CGSize(width:max(60,input.bounds.width),height:CGFloat.greatestFiniteMagnitude)).height))}
    @objc private func keyboard(_ note:Notification){guard let frame=note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else{return};let local=view.convert(frame,from:nil);let overlap=max(0,view.safeAreaLayoutGuide.layoutFrame.maxY-local.minY);bottom.constant = -overlap;let duration=note.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25;UIView.animate(withDuration:duration){self.view.layoutIfNeeded()};scrollEnd()}
    func tableView(_ tableView:UITableView,numberOfRowsInSection section:Int)->Int{messages.count}
    func tableView(_ tableView:UITableView,cellForRowAt indexPath:IndexPath)->UITableViewCell{let cell=tableView.dequeueReusableCell(withIdentifier:"bubble",for:indexPath) as! MessageBubbleCell;let item=messages[indexPath.row];cell.configure(item,mine:item.sender==mailboxOwner);return cell}
    func tableView(_ tableView:UITableView,didSelectRowAt indexPath:IndexPath){tableView.deselectRow(at:indexPath,animated:false);let text=messages[indexPath.row].text;let a=UIAlertController(title:nil,message:nil,preferredStyle:.actionSheet);a.addAction(UIAlertAction(title:Studio.t("Copy","Копировать"),style:.default){_ in UIPasteboard.general.string=text});a.addAction(UIAlertAction(title:Studio.t("Read aloud","Прочитать вслух"),style:.default){[weak self]_ in let u=AVSpeechUtterance(string:text);u.voice=AVSpeechSynthesisVoice(language:Studio.ru ? "ru-RU":"en-US");self?.speaker.stopSpeaking(at:.immediate);self?.speaker.speak(u)});a.addAction(UIAlertAction(title:Studio.t("Cancel","Отмена"),style:.cancel));if let p=a.popoverPresentationController{p.sourceView=tableView;p.sourceRect=tableView.rectForRow(at:indexPath)};present(a,animated:true)}
}
private final class MessageBubbleCell:UITableViewCell{
    private let bubble=UIView();private let body=UILabel();private let time=UILabel();private var left:NSLayoutConstraint!;private var right:NSLayoutConstraint!
    override init(style:UITableViewCell.CellStyle,reuseIdentifier:String?){super.init(style:style,reuseIdentifier:reuseIdentifier);backgroundColor = .clear;selectionStyle = .none;bubble.layer.cornerRadius=11;body.numberOfLines=0;body.font=UIFont.preferredFont(forTextStyle:.body);body.adjustsFontForContentSizeCategory=true;time.font = .monospacedDigitSystemFont(ofSize:11,weight:.regular);time.textAlignment = .right;let column=Studio.group([body,time],spacing:5);column.translatesAutoresizingMaskIntoConstraints=false;bubble.translatesAutoresizingMaskIntoConstraints=false;contentView.addSubview(bubble);bubble.addSubview(column);left=bubble.leadingAnchor.constraint(equalTo:contentView.leadingAnchor,constant:14);right=bubble.trailingAnchor.constraint(equalTo:contentView.trailingAnchor,constant:-14);NSLayoutConstraint.activate([bubble.topAnchor.constraint(equalTo:contentView.topAnchor,constant:4),bubble.bottomAnchor.constraint(equalTo:contentView.bottomAnchor,constant:-4),bubble.widthAnchor.constraint(lessThanOrEqualTo:contentView.widthAnchor,multiplier:0.78),bubble.leadingAnchor.constraint(greaterThanOrEqualTo:contentView.leadingAnchor,constant:14),bubble.trailingAnchor.constraint(lessThanOrEqualTo:contentView.trailingAnchor,constant:-14),column.topAnchor.constraint(equalTo:bubble.topAnchor,constant:9),column.bottomAnchor.constraint(equalTo:bubble.bottomAnchor,constant:-8),column.leadingAnchor.constraint(equalTo:bubble.leadingAnchor,constant:11),column.trailingAnchor.constraint(equalTo:bubble.trailingAnchor,constant:-11)]);left.isActive=true}
    required init?(coder:NSCoder){fatalError("Programmatic UI")}
    func configure(_ message:LabMessage,mine:Bool){left.isActive=false;right.isActive=false;if mine{right.isActive=true}else{left.isActive=true};bubble.backgroundColor=mine ? PraxisDesign.slate : PraxisDesign.surface;body.textColor=mine ? .white : Theme.text;time.textColor=mine ? UIColor(white:0.84,alpha:1) : Theme.secondary;body.text=message.text;time.text=DateFormatter.localizedString(from:message.date,dateStyle:.none,timeStyle:.short);accessibilityLabel=body.text}
}

final class LocalSessionsController: RefreshPage {
    override func viewDidLoad(){super.viewDidLoad();heading(Studio.t("Sessions","Сессии"));info(Studio.t("Current device","Текущее устройство"),UIDevice.current.systemName+" "+UIDevice.current.systemVersion);detail(Studio.t("Local alpha account. Remote sessions and token renewal require Praxis Cloud.","Локальный аккаунт Alpha. Удалённые сессии и обновление токенов требуют Praxis Cloud."));action(Studio.t("Simulate expired session","Сымитировать истечение сессии")){[weak self] in self?.open(ExpiredSessionController())}}
}
final class ExpiredSessionController: RefreshPage {
    override func viewDidLoad(){super.viewDidLoad();heading(Studio.t("Your session has expired","Ваша сессия истекла"));detail(Studio.t("Sign in again to continue. This is a local test; your data will be kept.","Войдите ещё раз. Это локальная проверка; ваши данные сохранятся."));action(Studio.t("Sign in again","Войти снова"),primary:true){[weak self] in Accounts.shared.logout();self?.resetRoot()}}
}
