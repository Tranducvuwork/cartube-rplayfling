import UIKit
import SwiftUI

class ExternalDisplaySceneDelegate: NSObject, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = UIHostingController(rootView: MirrorDisplayView())
        self.window = window
        window.makeKeyAndVisible()
        AppLogger.shared.log("External display connected: \(windowScene.screen.bounds)")
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        window = nil
        AppLogger.shared.log("External display disconnected")
    }
}
