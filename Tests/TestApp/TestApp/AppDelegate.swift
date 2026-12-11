import StrivacitySDK
import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    var authProvider: AuthProvider!

    func application(
        _: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options _: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }
}
