//
//  BookScene.swift
//  Книга сказок: все открытые главы можно перечитать перед сном.
//

import SpriteKit

final class BookScene: BaseScene {
    private var reader: StoryOverlay?

    override func build() {
        let contentTop = addHeader("Сказки", emoji: "📖")
        let save = Save.shared
        let opened = save.prologueSeen ? save.chaptersUnlocked : -1
        let count = max(1, opened + 2)
        let rowHeight = 76 * s
        let visibleTop = contentTop - 6 * s
        let content = makeScroll(contentHeight: CGFloat(count) * rowHeight + 30 * s,
                                 visibleTop: visibleTop, visibleBottom: bottomY)
        let width = Layout.contentWidth(size, max: 500)

        for i in 0..<count {
            let number = i
            let isOpen = number <= opened
            let y = visibleTop - rowHeight / 2 - CGFloat(i) * rowHeight
            let chapter = Story.chapter(number)
            let title = isOpen ? chapter.title : "Глава ещё не открыта…"
            let color = isOpen ? (number % 2 == 0 ? Palette.peach : Palette.sky) : Palette.grey
            let b = Button(title, icon: isOpen ? "📗" : "🔒", width: width / s, height: 62, color: color, fontSize: 16) { [weak self] in
                self?.openChapter(number, isOpen: isOpen)
            }
            b.position = CGPoint(x: size.width / 2, y: y)
            content.addChild(b)
        }

        if opened < 0 {
            let hint = SKLabelNode.paragraph("Начни первый полёт — и сказка откроется!", size: 16 * s,
                                             width: width, color: Palette.textSoft, font: Fonts.body)
            hint.position = CGPoint(x: size.width / 2, y: size.height * 0.35)
            ui.addChild(hint)
        }
    }

    private func openChapter(_ number: Int, isOpen: Bool) {
        guard isOpen else {
            toast("🔒 Эта сказка откроется в полёте!")
            return
        }
        let overlay = StoryOverlay(chapter: Story.chapter(number), size: size, finalButton: "Конец 💛") { [weak self] in
            self?.reader = nil
            _ = Badges.check(lastRunDistance: 0)
        }
        addChild(overlay)
        reader = overlay
    }

    override func handleTap(at point: CGPoint) {
        if let r = reader {
            r.handleTap(at: point, in: self)
            return
        }
        super.handleTap(at: point)
    }
}
