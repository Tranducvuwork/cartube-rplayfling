import UIKit
import AVFoundation

class RPFCarAppDelegate: NSObject, UIApplicationDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        configureAudioSession()
        AppLogger.shared.log("App launched")
        return true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        switch connectingSceneSession.role {
        case .carTemplateApplication:
            return UISceneConfiguration(name: "CarPlay", sessionRole: connectingSceneSession.role)
        case .windowExternalDisplayNonInteractive, .windowExternalDisplay:
            return UISceneConfiguration(name: "ExternalDisplay", sessionRole: connectingSceneSession.role)
        default:
            return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
        }
    }

    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback,
                mode: .moviePlayback,
                options: [.allowAirPlay, .allowBluetooth, .allowBluetoothA2DP]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            AppLogger.shared.log("Audio session setup failed: \(error)")
        }
    }
}
