import UIKit

@UIApplicationMain
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        self.window = window
        if #available(iOS 13, *) { window.overrideUserInterfaceStyle = [.unspecified, .light, .dark][max(0,min(2,UserDefaults.standard.integer(forKey: "praxis.theme")))] }
        showRoot()
        window.makeKeyAndVisible()
        return true
    }
    func showRoot() {
        if #available(iOS 13, *) { window?.overrideUserInterfaceStyle = [.unspecified, .light, .dark][max(0,min(2,UserDefaults.standard.integer(forKey: "praxis.theme")))] }
        if let account = Accounts.shared.current { Mailbox.shared.register(LabContact(id: account.email, name: WorkspaceData.value.name)); window?.rootViewController = WorkspaceTabs(); return }
        let root: UIViewController = WelcomeController()
        let nav = UINavigationController(rootViewController: root)
        nav.setNavigationBarHidden(true, animated: false)
        window?.rootViewController = nav
    }
}
