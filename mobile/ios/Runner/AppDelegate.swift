import UIKit
import Flutter

/// AppDelegate — Abdfaith Safe Agent (iOS entry point).
///
/// No native code beyond the Flutter embedding: all agent logic lives in
/// Dart (lib/) and in the Python agent server. No API keys or secrets here.
@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

