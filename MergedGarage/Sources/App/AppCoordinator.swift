import UIKit

@MainActor
final class AppCoordinator {
    private let environment: AppEnvironment
    private var window: UIWindow?

    init(environment: AppEnvironment) { self.environment = environment }

    func start(in window: UIWindow) {
        self.window = window
        let roots = [
            navigation(title: "首页", symbol: "car.fill", root: HomeViewController(environment: environment)),
            navigation(title: "车辆", symbol: "bolt.car", root: VehicleViewController()),
            navigation(title: "自动化", symbol: "dot.radiowaves.left.and.right", root: AutomationViewController(environment: environment)),
            navigation(title: "我的", symbol: "person.crop.circle", root: PlaceholderViewController(title: "我的", details: "账号、通知、诊断日志与设置。"))
        ]
        let floatingTabs = FloatingTabBarController(
            viewControllers: roots,
            items: [("首页", "car.fill"), ("车辆", "bolt.car"), ("自动化", "dot.radiowaves.left.and.right"), ("我的", "person.crop.circle")]
        )
        window.rootViewController = floatingTabs
        window.makeKeyAndVisible()
    }

    func applicationDidBecomeActive() { environment.ble.applicationStateChanged(isActive: true) }
    func applicationDidEnterBackground() { environment.ble.applicationStateChanged(isActive: false) }

    private func navigation(title: String, symbol: String, root: UIViewController) -> UINavigationController {
        root.title = title
        let nav = UINavigationController(rootViewController: root)
        nav.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: symbol), selectedImage: nil)
        return nav
    }
}
