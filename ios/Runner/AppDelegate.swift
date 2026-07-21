import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let key = loadMapsApiKeyFromAssets() {
      GMSServices.provideAPIKey(key)
    } else {
      print("Warning: Google Maps API key could not be loaded from API/.env asset")
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func loadMapsApiKeyFromAssets() -> String? {
    guard let mainBundlePath = Bundle.main.resourcePath else { return nil }
    let envPath = mainBundlePath + "/Frameworks/App.framework/flutter_assets/API/.env"
    let fallbackPath = mainBundlePath + "/flutter_assets/API/.env"
    
    let fileManager = FileManager.default
    var targetPath = envPath
    if !fileManager.fileExists(atPath: targetPath) {
      targetPath = fallbackPath
    }
    
    guard fileManager.fileExists(atPath: targetPath) else { return nil }
    
    do {
      let content = try String(contentsOfFile: targetPath, encoding: .utf8)
      let lines = content.components(separatedBy: .newlines)
      for line in lines {
        let parts = line.components(separatedBy: "=")
        if parts.count >= 2 && parts[0].trimmingCharacters(in: .whitespaces) == "GOOGLE_MAPS_API" {
          let val = parts[1].trimmingCharacters(in: .whitespaces)
          return val.replacingOccurrences(of: "\"", with: "").replacingOccurrences(of: "'", with: "")
        }
      }
    } catch {
      print("Error reading .env asset: \(error)")
    }
    return nil
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
