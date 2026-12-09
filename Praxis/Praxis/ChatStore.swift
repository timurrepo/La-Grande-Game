import Foundation

// Local-only mailbox transport. No network, identity verification, or encryption claim.
struct LabContact: Codable, Equatable { let id: String; let name: String }
enum LabThreadKind: String, Codable { case personal, demo, assistant }
struct LabMessage: Codable, Equatable {
    var id = UUID(); let sender: String; let text: String; var date = Date()
}
struct LabThread: Codable {
    let id: String; let kind: LabThreadKind; let peer: String; var title: String
    var messages: [LabMessage] = []; var archived = false; var unread = 0; var updated = Date()
}
final class Mailbox {
    static let shared = Mailbox(defaults: .standard)
    private let defaults: UserDefaults
    init(defaults: UserDefaults) { self.defaults = defaults }
    private let directoryKey = "praxis.mail.directory.v1"
    private func key(_ owner: String) -> String { "praxis.mail.v1." + owner }
    private func read<T: Decodable>(_ key: String, fallback: T) -> T {
        guard let data = defaults.data(forKey: key), let value = try? JSONDecoder().decode(T.self, from: data) else { return fallback }; return value
    }
    private func write<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }
    var contacts: [LabContact] { read(directoryKey, fallback: []) }
    func register(_ contact: LabContact) { var list = contacts; list.removeAll { $0.id == contact.id }; list.append(contact); write(list, directoryKey) }
    func erase(_ owner: String) { defaults.removeObject(forKey: key(owner)); write(contacts.filter { $0.id != owner }, directoryKey) }
    func threads(_ owner: String) -> [LabThread] { read(key(owner), fallback: []).sorted { $0.updated > $1.updated } }
    func thread(_ owner: String, _ id: String) -> LabThread? { threads(owner).first { $0.id == id } }
    private func save(_ owner: String, _ thread: LabThread) {
        var list = threads(owner); list.removeAll { $0.id == thread.id }; list.append(thread); write(list, key(owner))
    }
    @discardableResult func start(_ owner: String, kind: LabThreadKind, peer: String, title: String) -> String {
        let id = kind == .assistant ? UUID().uuidString : kind.rawValue + ":" + peer
        if thread(owner, id) == nil { save(owner, LabThread(id: id, kind: kind, peer: peer, title: title)) }; return id
    }
    @discardableResult func send(_ owner: String, thread id: String, text: String, russian: Bool) -> Bool {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= 4000, var item = thread(owner, id) else { return false }
        if item.kind == .personal && !contacts.contains(where: { $0.id == item.peer }) { return false }
        let message = LabMessage(sender: owner, text: text)
        item.messages.append(message); item.updated = message.date; item.archived = false
        if item.kind == .personal {
            let sender = contacts.first { $0.id == owner }?.name ?? owner
            let peerID = "personal:" + owner
            var remote = thread(item.peer, peerID) ?? LabThread(id: peerID, kind: .personal, peer: owner, title: sender)
            remote.title = sender; remote.messages.append(message); remote.updated = message.date; remote.unread += 1; remote.archived = false; save(item.peer, remote)
        } else {
            let answer = LabResponder.reply(text: text, history: item.messages, kind: item.kind, russian: russian)
            item.messages.append(LabMessage(sender: item.peer, text: answer)); item.updated = Date()
        }
        save(owner, item); return true
    }
    func markRead(_ owner: String, _ id: String) { if var t = thread(owner,id) { t.unread = 0; save(owner,t) } }
    func archive(_ owner: String, _ id: String, _ archive: Bool) { if var t = thread(owner,id) { t.archived = archive; save(owner,t) } }
    func rename(_ owner: String, _ id: String, _ title: String) { if var t = thread(owner,id), !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { t.title = String(title.prefix(80)); save(owner,t) } }
    func delete(_ owner: String, _ id: String) { write(threads(owner).filter { $0.id != id }, key(owner)) }
}
enum LabResponder {
    // Rule-based, not an LLM. Responses are educational prompts, never competency scores.
    static func reply(text: String, history: [LabMessage], kind: LabThreadKind, russian: Bool) -> String {
        func t(_ en: String, _ ru: String) -> String { russian ? ru : en }
        let q = text.lowercased(); let count = (history.count + 1) / 2
        if kind == .demo {
            let replies = [t("Thanks for reaching out. What would you like to discuss?", "Спасибо, что написал. Что хочешь обсудить?"), t("Could you give me a specific example?", "Можешь привести конкретный пример?"), t("That helps. What would you suggest as a next step?", "Понятно. Какой следующий шаг предлагаешь?"), t("Let's agree on a time to follow up.", "Давай договоримся, когда вернёмся к этому вопросу.")]
            return replies[(max(1,count)-1) % replies.count]
        }
        if q.contains("feedback") || q.contains("обратн") { return t("Try separating the observation, its impact and your request. What did the person actually do or say?", "Отдели наблюдаемый факт, его влияние и свою просьбу. Что именно человек сделал или сказал?") }
        if q.contains("conflict") || q.contains("конфликт") { return t("Identify what each person needs before proposing a solution. What do you think the disagreement is really about?", "Прежде чем предлагать решение, выясни потребности каждой стороны. В чём основное разногласие?") }
        if q.contains("delegate") || q.contains("делег") { return t("Define the expected outcome, decision boundaries and a check-in time. Which task are you considering?", "Определи ожидаемый результат, границы полномочий и время сверки. Какую задачу ты хочешь делегировать?") }
        if q.contains("goal") || q.contains("цель") || q.contains("smart") { return t("Choose one observable outcome and a deadline. How would you know you had achieved it?", "Выбери один измеримый результат и срок. Как ты поймёшь, что достиг цели?") }
        if q.contains("hello") || q.contains("привет") { return t("Hi. We can practise feedback, conflict management, delegation or goal setting. What are you working on?", "Привет. Можем потренировать обратную связь, работу с конфликтами, делегирование или постановку целей. Что выберешь?") }
        let fallback = [t("Describe the situation and what you want to achieve.", "Опиши ситуацию и желаемый результат."), t("What facts can you verify, rather than assume?", "Какие факты можно проверить, а не предположить?"), t("What might the other person need from this conversation?", "Что может быть нужно собеседнику в этом разговоре?"), t("Try writing your next sentence in plain, specific language.", "Попробуй сформулировать следующую фразу просто и конкретно.")]
        return fallback[(max(1,count)-1) % fallback.count]
    }
}
