import UIKit
import Flutter
import FirebaseCore
import GoogleMaps // <-- 1. Add this import

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    
    // 2. Initialize Google Maps BEFORE the plugin registration
    GMSServices.provideAPIKey("AIzaSyCeA2pei8DsTAc5ffbt7PnTxSRq5ullR8E")

    FirebaseApp.configure()

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
