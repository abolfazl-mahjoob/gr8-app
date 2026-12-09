import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var captureChannel: FlutterMethodChannel?
  private var captureArmed = false
  private var captureLatched = false
  private var captureTimer: Timer?
  private var covers: [UIView] = []

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "academy.gr8/capture_guard",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    captureChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(false)
        return
      }
      switch call.method {
      case "acquire":
        if self.captureLatched || self.isCaptureActive() {
          if self.captureArmed { self.detectCapture() }
          result(false)
          return
        }
        self.captureArmed = true
        self.startCaptureMonitoring()
        result(true)
      case "release":
        self.stopCaptureMonitoring()
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func activeWindows() -> [UIWindow] {
    return UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .filter { !$0.isHidden }
  }

  private func isCaptureActive() -> Bool {
    if #available(iOS 18.0, *) {
      if activeWindows().contains(where: { $0.traitCollection.sceneCaptureState == .active }) {
        return true
      }
    }
    return UIScreen.screens.contains { $0.isCaptured }
  }

  private func startCaptureMonitoring() {
    if captureTimer != nil { return }
    NotificationCenter.default.addObserver(
      self, selector: #selector(captureChanged(_:)),
      name: UIScreen.capturedDidChangeNotification, object: nil
    )
    NotificationCenter.default.addObserver(
      self, selector: #selector(screenshotTaken(_:)),
      name: UIApplication.userDidTakeScreenshotNotification, object: nil
    )
    // Observe scene-only changes as well as legacy screen notifications.
    let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
      guard let self = self, self.isCaptureActive() else { return }
      self.detectCapture()
    }
    captureTimer = timer
    RunLoop.main.add(timer, forMode: .common)
  }

  @objc private func captureChanged(_ notification: Notification) {
    if isCaptureActive() { detectCapture() }
  }

  @objc private func screenshotTaken(_ notification: Notification) {
    // This notification arrives AFTER the screenshot; it cannot erase it.
    detectCapture()
  }

  private func detectCapture() {
    guard captureArmed, !captureLatched else { return }
    captureLatched = true
    // Mask frames immediately while Dart disposes the video/audio session.
    for window in activeWindows() {
      let cover = UIView(frame: window.bounds)
      cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      cover.backgroundColor = .black
      window.addSubview(cover)
      covers.append(cover)
    }
    captureChannel?.invokeMethod("captureDetected", arguments: nil)
  }

  private func stopCaptureMonitoring() {
    captureArmed = false
    captureLatched = false
    captureTimer?.invalidate()
    captureTimer = nil
    NotificationCenter.default.removeObserver(
      self, name: UIScreen.capturedDidChangeNotification, object: nil
    )
    NotificationCenter.default.removeObserver(
      self, name: UIApplication.userDidTakeScreenshotNotification, object: nil
    )
    covers.forEach { $0.removeFromSuperview() }
    covers.removeAll()
  }
}
