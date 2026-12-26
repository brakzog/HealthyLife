import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    exclureDonneesDeLaSauvegarde()
    // Demandé par flutter_local_notifications.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  /// Exclut de la sauvegarde iCloud le dossier où l'appli range ses données
  /// (App Store 5.1.3(ii)). Même chemin que dans lib/donnees/depot.dart.
  private func exclureDonneesDeLaSauvegarde() {
    do {
      let fichiers = FileManager.default
      var dossier = try fichiers.url(
        for: .applicationSupportDirectory, in: .userDomainMask,
        appropriateFor: nil, create: true
      ).appendingPathComponent("donnees", isDirectory: true)
      try fichiers.createDirectory(at: dossier, withIntermediateDirectories: true)
      var valeurs = URLResourceValues()
      valeurs.isExcludedFromBackup = true
      try dossier.setResourceValues(valeurs)
    } catch {
      NSLog("Exclusion de la sauvegarde impossible : \(error)")
    }
  }
}
