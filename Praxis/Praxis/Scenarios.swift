import Foundation

struct Scenario: Codable {
    let titleEN: String; let titleRU: String; let briefEN: String; let briefRU: String; let openerEN: String; let openerRU: String; let repliesEN: [String]; let repliesRU: [String]
    var title: String { Studio.t(titleEN,titleRU) }
    var brief: String { Studio.t(briefEN,briefRU) }
    var opener: String { Studio.t(openerEN,openerRU) }
    func response(turn: Int, level: Int) -> String {
        let replies = Studio.ru ? repliesRU : repliesEN
        if level == 0 && turn == 0 { return Studio.t("I want to understand. What would a good outcome look like?", "Хочу понять. Какой результат был бы хорошим?") }
        if level == 2 && turn == 1 { return Studio.t("I hear you, but I don't think you have considered my side of this.", "Я слышу тебя, но думаю, что мою сторону не учли.") }
        return replies.indices.contains(turn) ? replies[turn] : Studio.t("What should we agree on next?", "О чём договоримся дальше?")
    }
}
enum ScenarioCatalog {
    static let all: [Scenario] = {
        guard let url = Bundle.main.url(forResource:"scenarios",withExtension:"json",subdirectory:"LearningLibrary"), let data = try? Data(contentsOf:url), let content = try? JSONDecoder().decode([Scenario].self,from:data), !content.isEmpty else { return [] }
        return content
    }()
}
