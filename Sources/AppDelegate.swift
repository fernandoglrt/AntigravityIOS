import UIKit

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        configureGlobalAppearance()

        let win = UIWindow(frame: UIScreen.main.bounds)
        let chatVC = ChatViewController()
        let nav = DarkNavigationController(rootViewController: chatVC)
        win.rootViewController = nav
        win.backgroundColor = Theme.bgPrimary
        win.makeKeyAndVisible()
        self.window = win
        return true
    }

    private func configureGlobalAppearance() {
        let navBar = UINavigationBar.appearance()
        navBar.barStyle = .black
        navBar.barTintColor = Theme.bgElevated
        navBar.tintColor = Theme.accent
        navBar.isTranslucent = false
        navBar.titleTextAttributes = [
            .foregroundColor: Theme.textPrimary,
            .font: UIFont.systemFont(ofSize: 17, weight: .semibold)
        ]

        UITextField.appearance().keyboardAppearance = .dark
        UITextView.appearance().keyboardAppearance = .dark
    }
}

class DarkNavigationController: UINavigationController {
    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }
}
