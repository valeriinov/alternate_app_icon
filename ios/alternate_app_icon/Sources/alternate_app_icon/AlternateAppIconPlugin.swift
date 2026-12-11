import Flutter
import UIKit

public final class AlternateAppIconPlugin: NSObject, FlutterPlugin {
  private var decision = IconRequestDecision<FlutterResult>()
  private var becomeActiveObserver: NSObjectProtocol?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "alternate_app_icon",
      binaryMessenger: registrar.messenger()
    )
    registrar.addMethodCallDelegate(AlternateAppIconPlugin(), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isSupported":
      result(UIApplication.shared.supportsAlternateIcons)
    case "currentIcon":
      result(UIApplication.shared.alternateIconName)
    case "availableIcons":
      result(availableIconNames().sorted())
    case "setIcon":
      setIcon(call, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func setIcon(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let arguments = call.arguments as? [String: Any] else {
      result(FlutterError(code: "invalid_arguments", message: "Expected {'name': String?}.", details: nil))
      return
    }
    let name = arguments["name"] as? String
    let outcome = decision.submit(
      name: name,
      reply: result,
      environment: environment(),
      isActive: UIApplication.shared.applicationState == .active
    )
    perform(outcome, reply: result)
  }

  private func perform(_ outcome: IconRequestDecision<FlutterResult>.Outcome, reply: @escaping FlutterResult) {
    switch outcome {
    case .fail(let code, let message):
      reply(FlutterError(code: code, message: message, details: nil))
    case .succeed:
      reply(nil)
    case .wait:
      observeBecomeActive()
    case .apply(let name):
      UIApplication.shared.setAlternateIconName(name) { error in
        DispatchQueue.main.async { [weak self] in
          reply(error.map { FlutterError(code: "set_icon_failed", message: $0.localizedDescription, details: nil) })
          self?.finishApply()
        }
      }
    }
  }

  private func finishApply() {
    decision.finishApply()
    guard decision.hasPending else {
      return
    }
    if UIApplication.shared.applicationState == .active {
      resumePending()
    } else {
      observeBecomeActive()
    }
  }

  private func observeBecomeActive() {
    guard becomeActiveObserver == nil else {
      return
    }
    becomeActiveObserver = NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      self?.resumePending()
    }
  }

  private func resumePending() {
    if let observer = becomeActiveObserver {
      NotificationCenter.default.removeObserver(observer)
      becomeActiveObserver = nil
    }
    let resolution = decision.resolve(environment: environment())
    resolution.superseded.forEach { $0(nil) }
    guard let latest = resolution.latest else {
      return
    }
    perform(latest.outcome, reply: latest.reply)
  }

  private func environment() -> IconRequestDecision<FlutterResult>.Environment {
    return IconRequestDecision<FlutterResult>.Environment(
      supportsAlternateIcons: UIApplication.shared.supportsAlternateIcons,
      currentIcon: UIApplication.shared.alternateIconName,
      availableIcons: availableIconNames()
    )
  }

  private func availableIconNames() -> Set<String> {
    let icons = Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any]
    let alternates = icons?["CFBundleAlternateIcons"] as? [String: Any]
    return alternates.map { Set($0.keys) } ?? []
  }
}
