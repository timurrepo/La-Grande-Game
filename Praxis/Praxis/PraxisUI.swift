import UIKit

// K&D Praxis visual components. UIKit is only the rendering and input layer.
enum PraxisDesign {
    static let midnight = UIColor(red: 16/255, green: 27/255, blue: 43/255, alpha: 1)
    static let slate = UIColor(red: 24/255, green: 43/255, blue: 64/255, alpha: 1)
    static let champagne = UIColor(red: 213/255, green: 188/255, blue: 139/255, alpha: 1)
    static func adaptive(_ light: UIColor, _ dark: UIColor) -> UIColor {
        let mode = UserDefaults.standard.integer(forKey: "praxis.theme")
        if mode == 1 { return light }; if mode == 2 { return dark }
        if #available(iOS 13, *) { return UIColor { $0.userInterfaceStyle == .dark ? dark : light } }
        return light
    }
    static var canvas: UIColor { adaptive(UIColor(white: 0.97, alpha: 1), UIColor(white: 0.10, alpha: 1)) }
    static var surface: UIColor { adaptive(.white, UIColor(white: 0.15, alpha: 1)) }
    static var border: UIColor { adaptive(UIColor(white: 0.87, alpha: 1), UIColor(white: 0.27, alpha: 1)) }
    static var text: UIColor { adaptive(midnight, UIColor(white: 0.96, alpha: 1)) }
    static var muted: UIColor { adaptive(UIColor(white: 0.35, alpha: 1), UIColor(white: 0.70, alpha: 1)) }
    static var accent: UIColor { adaptive(UIColor(red: 0.12, green: 0.39, blue: 0.35, alpha: 1), UIColor(red: 0.42, green: 0.75, blue: 0.69, alpha: 1)) }
}

final class PraxisSurface: UIView {
    private let branded: Bool
    init(branded: Bool = false) {
        self.branded = branded; super.init(frame: .zero)
        isUserInteractionEnabled = false; layer.cornerRadius = 16; layer.borderWidth = branded ? 0 : 1
        refresh()
    }
    required init?(coder: NSCoder) { fatalError("Programmatic UI") }
    private func refresh() { backgroundColor = branded ? PraxisDesign.slate : PraxisDesign.surface; layer.borderColor = PraxisDesign.border.cgColor }
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) { super.traitCollectionDidChange(previousTraitCollection); refresh() }
}

final class PraxisButton: UIButton {
    init(_ title: String, primary: Bool = false) {
        super.init(frame: .zero)
        setTitle(title, for: .normal); titleLabel?.font = UIFontMetrics.default.scaledFont(for: .systemFont(ofSize: 16, weight: .semibold)); titleLabel?.adjustsFontForContentSizeCategory = true
        titleLabel?.numberOfLines = 0; titleLabel?.textAlignment = .center
        setTitleColor(primary ? .white : PraxisDesign.text, for: .normal)
        backgroundColor = primary ? PraxisDesign.slate : PraxisDesign.surface
        contentEdgeInsets = UIEdgeInsets(top: 14, left: 12, bottom: 14, right: 12)
        layer.cornerRadius = 12; heightAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true
        accessibilityTraits = .button
    }
    required init?(coder: NSCoder) { fatalError("Programmatic UI") }
    override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.65 : 1 } }
}

final class PraxisField: UITextField {
    override init(frame: CGRect) {
        super.init(frame: frame); backgroundColor = PraxisDesign.surface; layer.cornerRadius = 11; layer.borderWidth = 1; layer.borderColor = PraxisDesign.border.cgColor; textColor = PraxisDesign.text; tintColor = PraxisDesign.accent
        if UserDefaults.standard.integer(forKey: "praxis.theme") == 2 { keyboardAppearance = .dark }
    }
    required init?(coder: NSCoder) { fatalError("Programmatic UI") }
    override func textRect(forBounds bounds: CGRect) -> CGRect { bounds.insetBy(dx: 14, dy: 0) }
    override func editingRect(forBounds bounds: CGRect) -> CGRect { textRect(forBounds: bounds) }
    override func placeholderRect(forBounds bounds: CGRect) -> CGRect { textRect(forBounds: bounds) }
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) { super.traitCollectionDidChange(previousTraitCollection); layer.borderColor = PraxisDesign.border.cgColor }
}

final class PraxisHeader: UIView {
    init(back: Bool, target: Any, action: Selector) {
        super.init(frame: .zero); backgroundColor = PraxisDesign.midnight; layer.cornerRadius = 15
        let brand = Studio.group([Studio.text("Praxis Lab", 23, .semibold, color: PraxisDesign.champagne), Studio.text("K&D PRAXIS", 11, .medium, color: UIColor(white: 0.82, alpha: 1))], spacing: 3)
        let row = Studio.group([], axis: .horizontal, spacing: 12); row.alignment = .center
        if back {
            let button = UIButton(type: .custom); button.setTitle("‹", for: .normal); button.titleLabel?.font = .systemFont(ofSize: 36, weight: .light); button.setTitleColor(.white, for: .normal); button.accessibilityLabel = Studio.t("Back", "Назад"); button.addTarget(target, action: action, for: .touchUpInside)
            button.widthAnchor.constraint(equalToConstant: 44).isActive = true; button.heightAnchor.constraint(equalToConstant: 44).isActive = true; row.addArrangedSubview(button)
        }
        brand.setContentHuggingPriority(.required, for: .horizontal); row.addArrangedSubview(brand); row.addArrangedSubview(UIView())
        let name = Accounts.shared.current == nil ? "" : WorkspaceData.value.name; let initials = name.split(separator: " ").prefix(2).map { String($0.prefix(1)) }.joined().uppercased()
        if !initials.isEmpty {
            let avatar = Studio.text(initials, 15, .medium, color: .white); avatar.textAlignment = .center; avatar.backgroundColor = PraxisDesign.slate; avatar.layer.cornerRadius = 19; avatar.clipsToBounds = true; avatar.widthAnchor.constraint(equalToConstant: 38).isActive = true; avatar.heightAnchor.constraint(equalToConstant: 38).isActive = true; row.addArrangedSubview(avatar)
        }
        row.translatesAutoresizingMaskIntoConstraints = false; addSubview(row)
        NSLayoutConstraint.activate([row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14), row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14), row.topAnchor.constraint(equalTo: topAnchor, constant: 13), row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -13)])
    }
    required init?(coder: NSCoder) { fatalError("Programmatic UI") }
}

final class PraxisTabButton: UIControl {
    private let glyph = UIImageView(); private let caption = UILabel(); private let indicator = UIView()
    init(title: String, icon: UIImage?) {
        super.init(frame: .zero); isAccessibilityElement = true; accessibilityLabel = title; accessibilityTraits = .button
        glyph.image = icon; glyph.contentMode = .scaleAspectFit; glyph.heightAnchor.constraint(equalToConstant: 23).isActive = true
        caption.text = title; caption.font = .systemFont(ofSize: 11, weight: .medium); caption.adjustsFontSizeToFitWidth = true; caption.minimumScaleFactor = 0.75; caption.textAlignment = .center
        indicator.layer.cornerRadius = 2; indicator.heightAnchor.constraint(equalToConstant: 3).isActive = true
        let column = Studio.group([indicator, glyph, caption], spacing: 5); column.isUserInteractionEnabled = false; column.translatesAutoresizingMaskIntoConstraints = false; addSubview(column)
        NSLayoutConstraint.activate([column.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 3), column.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -3), column.centerYAnchor.constraint(equalTo: centerYAnchor)])
        refresh()
    }
    required init?(coder: NSCoder) { fatalError("Programmatic UI") }
    override var isSelected: Bool { didSet { refresh() } }
    override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.65 : 1 } }
    private func refresh() { let c = isSelected ? PraxisDesign.accent : PraxisDesign.muted; glyph.tintColor = c; caption.textColor = c; indicator.backgroundColor = isSelected ? c : .clear; accessibilityTraits = isSelected ? [.button,.selected] : .button }
}

// Own tab shell. Navigation controllers are used only for push/pop, never for visible chrome.
final class WorkspaceTabs: UIViewController {
    private let content = UIView(); private let dock = UIView(); private var buttons: [PraxisTabButton] = []
    private var active: UINavigationController?; private var pages: [UINavigationController] = []; private var index = 0; private var visible = false
    override func viewDidLoad() {
        super.viewDidLoad(); view.backgroundColor = PraxisDesign.canvas; dock.backgroundColor = PraxisDesign.surface
        let roots: [UIViewController] = [WorkspaceController(), PracticeController(), ProgressController(), ProfileController()]
        pages = roots.map { root in let nav = UINavigationController(rootViewController: root); nav.setNavigationBarHidden(true, animated: false); return nav }
        let titles = [Studio.t("Home","Главная"),Studio.t("Practice","Практика"),Studio.t("Progress","Прогресс"),Studio.t("Profile","Профиль")]
        let items = titles.enumerated().map { i, title -> PraxisTabButton in let b = PraxisTabButton(title: title, icon: Studio.icon(i)); b.tag = i; b.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside); return b }; buttons = items
        let row = Studio.group(items, axis: .horizontal, spacing: 4); row.distribution = .fillEqually
        let line = UIView(); line.backgroundColor = PraxisDesign.border
        [content,dock,line,row].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }; view.addSubview(content); view.addSubview(dock); dock.addSubview(line); dock.addSubview(row)
        NSLayoutConstraint.activate([content.topAnchor.constraint(equalTo: view.topAnchor), content.leadingAnchor.constraint(equalTo: view.leadingAnchor), content.trailingAnchor.constraint(equalTo: view.trailingAnchor), content.bottomAnchor.constraint(equalTo: dock.topAnchor), dock.leadingAnchor.constraint(equalTo: view.leadingAnchor), dock.trailingAnchor.constraint(equalTo: view.trailingAnchor), dock.bottomAnchor.constraint(equalTo: view.bottomAnchor), dock.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -62), line.topAnchor.constraint(equalTo: dock.topAnchor),line.leadingAnchor.constraint(equalTo: dock.leadingAnchor),line.trailingAnchor.constraint(equalTo: dock.trailingAnchor),line.heightAnchor.constraint(equalToConstant: 1),row.topAnchor.constraint(equalTo: dock.topAnchor,constant: 1),row.leadingAnchor.constraint(equalTo: dock.safeAreaLayoutGuide.leadingAnchor,constant: 8),row.trailingAnchor.constraint(equalTo: dock.safeAreaLayoutGuide.trailingAnchor,constant: -8),row.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)])
        selectTab(0)
    }
    override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); visible = true }
    override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); visible = false }
    @objc private func tapped(_ sender: UIControl) { if sender.tag == index { active?.popToRootViewController(animated: true) } else { selectTab(sender.tag) } }
    func selectTab(_ next: Int) {
        guard pages.indices.contains(next) else { return }; let incoming = pages[next]; guard incoming !== active else { return }
        let outgoing = active; outgoing?.willMove(toParent: nil); addChild(incoming)
        if visible { outgoing?.beginAppearanceTransition(false, animated: false); incoming.beginAppearanceTransition(true, animated: false) }
        incoming.view.translatesAutoresizingMaskIntoConstraints = false; content.addSubview(incoming.view); NSLayoutConstraint.activate([incoming.view.topAnchor.constraint(equalTo: content.topAnchor), incoming.view.bottomAnchor.constraint(equalTo: content.bottomAnchor), incoming.view.leadingAnchor.constraint(equalTo: content.leadingAnchor), incoming.view.trailingAnchor.constraint(equalTo: content.trailingAnchor)])
        outgoing?.view.removeFromSuperview()
        if visible { outgoing?.endAppearanceTransition(); incoming.endAppearanceTransition() }
        outgoing?.removeFromParent(); incoming.didMove(toParent: self); active = incoming; index = next
        for b in buttons { b.isSelected = b.tag == next }
    }
}
