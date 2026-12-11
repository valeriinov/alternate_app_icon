struct IconRequestDecision<Reply> {
  struct Environment {
    let supportsAlternateIcons: Bool
    let currentIcon: String?
    let availableIcons: Set<String>
  }

  enum Outcome: Equatable {
    case fail(code: String, message: String)
    case succeed
    case apply(name: String?)
    case wait
  }

  struct Resolution {
    let superseded: [Reply]
    let latest: (reply: Reply, outcome: Outcome)?
  }

  private var pending: [(name: String?, reply: Reply)] = []
  private var isApplying = false

  var hasPending: Bool {
    return !pending.isEmpty
  }

  mutating func submit(
    name: String?,
    reply: Reply,
    environment: Environment,
    isActive: Bool
  ) -> Outcome {
    let outcome = Self.decide(name: name, environment: environment)
    if case .fail = outcome {
      return outcome
    }
    guard !isApplying, pending.isEmpty else {
      pending.append((name: name, reply: reply))
      return .wait
    }
    if outcome == .succeed {
      return outcome
    }
    guard isActive else {
      pending.append((name: name, reply: reply))
      return .wait
    }
    isApplying = true
    return outcome
  }

  mutating func finishApply() {
    isApplying = false
  }

  mutating func resolve(environment: Environment) -> Resolution {
    guard !isApplying, let last = pending.last else {
      return Resolution(superseded: [], latest: nil)
    }
    let superseded = pending.dropLast().map { $0.reply }
    pending = []
    let outcome = Self.decide(name: last.name, environment: environment)
    if case .apply = outcome {
      isApplying = true
    }
    return Resolution(superseded: superseded, latest: (reply: last.reply, outcome: outcome))
  }

  private static func decide(name: String?, environment: Environment) -> Outcome {
    guard environment.supportsAlternateIcons else {
      return .fail(code: "unsupported", message: "The device cannot change the app icon.")
    }
    if let name, !environment.availableIcons.contains(name) {
      return .fail(code: "unknown_icon", message: "Unknown alternate icon: \(name).")
    }
    guard name != environment.currentIcon else {
      return .succeed
    }
    return .apply(name: name)
  }
}
