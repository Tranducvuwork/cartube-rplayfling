import SwiftUI

@main
struct rPlayFlingApp: App {
    @UIApplicationDelegateAdaptor(RPFCarAppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
