import UIKit

@MainActor
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var coordinator: AppCoordinator?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        let coordinator = AppCoordinator(environment: AppEnvironment())
        self.window = window
        self.coordinator = coordinator
        coordinator.start(in: window)
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        coordinator?.applicationDidBecomeActive()
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        coordinator?.applicationDidEnterBackground()
    }
}
