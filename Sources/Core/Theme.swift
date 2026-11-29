//
//  Theme.swift
//  Тёмная («ночная сказка») и светлая («дневная сказка») темы, палитра и адаптивная вёрстка.
//

import SpriteKit
import UIKit

// MARK: - Режим темы

enum ThemeMode: Int {
    case system = 0, dark, light

    var title: String {
        switch self {
        case .system: return "Авто"
        case .dark: return "Ночь"
        case .light: return "День"
        }
    }

    var icon: String {
        switch self {
        case .system: return "🌗"
        case .dark: return "🌙"
        case .light: return "☀️"
        }
    }

    var next: ThemeMode { ThemeMode(rawValue: (rawValue + 1) % 3) ?? .system }
}

enum Theme {
    static let didChange = Notification.Name("Lumi.themeDidChange")
    private static let key = "lumi.theme"

    static var mode: ThemeMode = ThemeMode(rawValue: UserDefaults.standard.integer(forKey: key)) ?? .system {
        didSet {
            UserDefaults.standard.set(mode.rawValue, forKey: key)
            if oldValue != mode { notify() }
        }
    }

    static var systemIsDark = true {
        didSet { if oldValue != systemIsDark && mode == .system { notify() } }
    }

    static var isDark: Bool {
        switch mode {
        case .system: return systemIsDark
        case .dark: return true
        case .light: return false
        }
    }

    static func notify() {
        NotificationCenter.default.post(name: didChange, object: nil)
    }
}

// MARK: - Палитра интерфейса (мягкие, «детские» пастельные цвета)

enum Palette {
    private static func pick(_ dark: SKColor, _ light: SKColor) -> SKColor {
        Theme.isDark ? dark : light
    }

    static var background: SKColor { pick(SKColor(hex: 0x1B1640), SKColor(hex: 0xFFF6EC)) }
    static var text: SKColor { pick(SKColor(hex: 0xFFF8F0), SKColor(hex: 0x3A2E5C)) }
    static var textSoft: SKColor { pick(SKColor(hex: 0xFFF8F0, alpha: 0.65), SKColor(hex: 0x3A2E5C, alpha: 0.6)) }
    static var textFaint: SKColor { pick(SKColor(hex: 0xFFF8F0, alpha: 0.3), SKColor(hex: 0x3A2E5C, alpha: 0.25)) }
    static var panel: SKColor { pick(SKColor(hex: 0x2C2560, alpha: 0.92), SKColor(hex: 0xFFFFFF, alpha: 0.94)) }
    static var panelStroke: SKColor { pick(SKColor(hex: 0x8F83FF, alpha: 0.5), SKColor(hex: 0xE6CCB8)) }
    static var overlay: SKColor { pick(SKColor(hex: 0x0D0A24, alpha: 0.7), SKColor(hex: 0xFFF6EC, alpha: 0.75)) }
    static var shadow: SKColor { pick(SKColor(white: 0, alpha: 0.35), SKColor(hex: 0x7A5A3A, alpha: 0.18)) }

    static var sun: SKColor { pick(SKColor(hex: 0xFFD866), SKColor(hex: 0xFFB830)) }
    static var pink: SKColor { pick(SKColor(hex: 0xFF8FC7), SKColor(hex: 0xFF6FAE)) }
    static var mint: SKColor { pick(SKColor(hex: 0x7DF2C8), SKColor(hex: 0x3CCB98)) }
    static var sky: SKColor { pick(SKColor(hex: 0x7CC8FF), SKColor(hex: 0x4AA8F0)) }
    static var lavender: SKColor { pick(SKColor(hex: 0xB9A2FF), SKColor(hex: 0x9C7DF5)) }
    static var peach: SKColor { pick(SKColor(hex: 0xFFB48A), SKColor(hex: 0xFF9466)) }
    static var berry: SKColor { pick(SKColor(hex: 0xFF6B8B), SKColor(hex: 0xF04A6E)) }
    static var grey: SKColor { pick(SKColor(hex: 0x8D8AA8), SKColor(hex: 0x9A97B0)) }

    /// Свечение: сложение на тёмном фоне, обычное смешивание на светлом.
    static var glowBlend: SKBlendMode { Theme.isDark ? .add : .alpha }

    static var rainbow: [SKColor] {
        [berry, peach, sun, mint, sky, lavender]
    }
}

// MARK: - Цвета

extension SKColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255
        let g = CGFloat((hex >> 8) & 0xFF) / 255
        let b = CGFloat(hex & 0xFF) / 255
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }

    var rgba: (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if !getRed(&r, green: &g, blue: &b, alpha: &a) {
            var w: CGFloat = 0
            getWhite(&w, alpha: &a)
            r = w; g = w; b = w
        }
        return (r, g, b, a)
    }

    func mixed(with other: SKColor, _ t: CGFloat) -> SKColor {
        let a = rgba
        let b = other.rgba
        let k = t.clamped(0, 1)
        return SKColor(red: a.r + (b.r - a.r) * k,
                       green: a.g + (b.g - a.g) * k,
                       blue: a.b + (b.b - a.b) * k,
                       alpha: a.a + (b.a - a.a) * k)
    }

    func withAlpha(_ alpha: CGFloat) -> SKColor {
        withAlphaComponent(alpha)
    }

    static func hue(_ h: CGFloat, saturation: CGFloat = 0.55, brightness: CGFloat = 1) -> SKColor {
        var value = h.truncatingRemainder(dividingBy: 1)
        if value < 0 { value += 1 }
        return SKColor(hue: value, saturation: saturation, brightness: brightness, alpha: 1)
    }
}

// MARK: - Адаптивная вёрстка (iPhone и iPad)

enum Layout {
    /// Масштаб интерфейса и игровых объектов. 1.0 — iPhone шириной 390 pt.
    private(set) static var scale: CGFloat = 1
    private(set) static var screen: CGSize = CGSize(width: 390, height: 844)

    static var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    static func update(for size: CGSize) {
        screen = size
        let byWidth = size.width / 390
        let byHeight = size.height / 760
        scale = min(byWidth, byHeight).clamped(0.82, 1.75)
    }

    static func s(_ value: CGFloat) -> CGFloat { value * scale }

    /// Ширина контента: на iPad не растягиваем панели на весь экран.
    static func contentWidth(_ size: CGSize, max maxWidth: CGFloat = 560) -> CGFloat {
        min(size.width - s(28), s(maxWidth))
    }

    /// Количество колонок сетки в зависимости от ширины.
    static func columns(for width: CGFloat, cell: CGFloat) -> Int {
        max(2, min(6, Int(width / cell)))
    }
}
