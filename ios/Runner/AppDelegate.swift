import UIKit
import Flutter
import FirebaseCore
import FirebaseMessaging

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    protectLocalDocuments()
    FirebaseApp.configure()

    // Set notification delegate for foreground alerts
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func protectLocalDocuments() {
    let files = FileManager.default
    do {
      var documents = try files.url(for: .documentDirectory, in: .userDomainMask,
                                    appropriateFor: nil, create: true)
      let protection: [FileAttributeKey: Any] = [.protectionKey: FileProtectionType.completeUnlessOpen]
      try files.setAttributes(protection, ofItemAtPath: documents.path)
      // These directories contain device-bound Hive records, migration files,
      // logs and reloadable SDK caches. A new device reloads its own UID's cloud data.
      var backupValues = URLResourceValues()
      backupValues.isExcludedFromBackup = true
      try documents.setResourceValues(backupValues)
      var support = try files.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                  appropriateFor: nil, create: true)
      try support.setResourceValues(backupValues)
      var cache = try files.url(for: .cachesDirectory, in: .userDomainMask,
                                appropriateFor: nil, create: true)
      try cache.setResourceValues(backupValues)
      for url in try files.contentsOfDirectory(at: documents, includingPropertiesForKeys: nil) {
        if url.pathExtension == "hive" || url.pathExtension == "lock" {
          try files.setAttributes(protection, ofItemAtPath: url.path)
        }
      }
    } catch {
      NSLog("Unable to apply document protection")
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
