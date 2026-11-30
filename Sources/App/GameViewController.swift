//
//  GameViewController.swift
//  Хост для SKView: запускает меню, следит за системной темой, работает на iPhone и iPad.
//

import UIKit
import SpriteKit

final class GameViewController: UIViewController {
    private var skView: SKView? { view as? SKView }

    override func loadView() {
        view = SKView(frame: UIScreen.main.bounds)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        skView?.ignoresSiblingOrder = true
        skView?.preferredFramesPerSecond = 60
        skView?.isMultipleTouchEnabled = false
        syncSystemTheme()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard let skView = skView, skView.bounds.size != .zero else { return }
        Layout.update(for: skView.bounds.size)
        if skView.scene == nil {
            let scene = MenuScene(size: skView.bounds.size)
            scene.scaleMode = .resizeFill
            skView.presentScene(scene)
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        syncSystemTheme()
    }

    /// Тёмная тема в системе появилась в iOS 13. На более старых версиях по умолчанию — «ночная сказка».
    private func syncSystemTheme() {
        if #available(iOS 13.0, *) {
            Theme.systemIsDark = traitCollection.userInterfaceStyle == .dark
        } else {
            Theme.systemIsDark = true
        }
        view.backgroundColor = Palette.background
    }

    override var prefersStatusBarHidden: Bool { true }
    override var shouldAutorotate: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { Layout.isPad ? .all : .portrait }
}
