import Testing

@testable import alternate_app_icon

struct RunnerTests {
  typealias Decision = IconRequestDecision<Int>

  private func environment(
    supports: Bool = true,
    current: String? = nil,
    available: Set<String> = ["newYear", "summer"]
  ) -> Decision.Environment {
    return Decision.Environment(
      supportsAlternateIcons: supports,
      currentIcon: current,
      availableIcons: available
    )
  }

  @Test func unsupportedDeviceFails() {
    var decision = Decision()
    let outcome = decision.submit(name: "newYear", reply: 1, environment: environment(supports: false), isActive: true)
    guard case .fail(let code, _) = outcome else {
      Issue.record("Expected a failure, got \(outcome)")
      return
    }
    #expect(code == "unsupported")
  }

  @Test func unknownIconFails() {
    var decision = Decision()
    let outcome = decision.submit(name: "missing", reply: 1, environment: environment(), isActive: true)
    guard case .fail(let code, _) = outcome else {
      Issue.record("Expected a failure, got \(outcome)")
      return
    }
    #expect(code == "unknown_icon")
  }

  @Test func sameIconSucceedsWithoutApplying() {
    var decision = Decision()
    let outcome = decision.submit(name: "newYear", reply: 1, environment: environment(current: "newYear"), isActive: true)
    #expect(outcome == .succeed)
  }

  @Test func primaryIconWhenAlreadyPrimarySucceeds() {
    var decision = Decision()
    let outcome = decision.submit(name: nil, reply: 1, environment: environment(), isActive: true)
    #expect(outcome == .succeed)
  }

  @Test func differentIconAppliesWhenActive() {
    var decision = Decision()
    let outcome = decision.submit(name: "newYear", reply: 1, environment: environment(), isActive: true)
    #expect(outcome == .apply(name: "newYear"))
  }

  @Test func primaryIconAppliesFromAlternate() {
    var decision = Decision()
    let outcome = decision.submit(name: nil, reply: 1, environment: environment(current: "newYear"), isActive: true)
    #expect(outcome == .apply(name: nil))
  }

  @Test func inactiveAppWaits() {
    var decision = Decision()
    let outcome = decision.submit(name: "newYear", reply: 1, environment: environment(), isActive: false)
    #expect(outcome == .wait)
    #expect(decision.hasPending)
  }

  @Test func inactiveAppStillFailsOnUnknownIcon() {
    var decision = Decision()
    let outcome = decision.submit(name: "missing", reply: 1, environment: environment(), isActive: false)
    #expect(outcome == .fail(code: "unknown_icon", message: "Unknown alternate icon: missing."))
    #expect(!decision.hasPending)
  }

  @Test func lastPendingRequestWinsAndEarlierOnesSucceed() {
    var decision = Decision()
    _ = decision.submit(name: "newYear", reply: 1, environment: environment(), isActive: false)
    _ = decision.submit(name: "summer", reply: 2, environment: environment(), isActive: false)
    _ = decision.submit(name: nil, reply: 3, environment: environment(current: "summer"), isActive: false)

    let resolution = decision.resolve(environment: environment(current: "summer"))

    #expect(resolution.superseded == [1, 2])
    #expect(resolution.latest?.reply == 3)
    #expect(resolution.latest?.outcome == .apply(name: nil))
    #expect(!decision.hasPending)
  }

  @Test func pendingRequestForCurrentIconSucceeds() {
    var decision = Decision()
    _ = decision.submit(name: "newYear", reply: 1, environment: environment(), isActive: false)

    let resolution = decision.resolve(environment: environment(current: "newYear"))

    #expect(resolution.superseded.isEmpty)
    #expect(resolution.latest?.outcome == .succeed)
  }

  @Test func activeRequestQueuesBehindPending() {
    var decision = Decision()
    _ = decision.submit(name: "newYear", reply: 1, environment: environment(), isActive: false)
    let outcome = decision.submit(name: "summer", reply: 2, environment: environment(), isActive: true)
    #expect(outcome == .wait)
  }

  @Test func currentIconSucceedsWhenInactiveWithEmptyQueue() {
    var decision = Decision()
    let outcome = decision.submit(name: "newYear", reply: 1, environment: environment(current: "newYear"), isActive: false)
    #expect(outcome == .succeed)
    #expect(!decision.hasPending)
  }

  @Test func currentIconQueuesBehindPending() {
    var decision = Decision()
    _ = decision.submit(name: "summer", reply: 1, environment: environment(current: "newYear"), isActive: false)
    let outcome = decision.submit(name: "newYear", reply: 2, environment: environment(current: "newYear"), isActive: false)
    #expect(outcome == .wait)
  }

  @Test func requestsDuringApplyQueueAndLastWins() {
    var decision = Decision()
    let first = decision.submit(name: "newYear", reply: 1, environment: environment(), isActive: true)
    let second = decision.submit(name: "summer", reply: 2, environment: environment(), isActive: true)
    let third = decision.submit(name: nil, reply: 3, environment: environment(), isActive: true)
    #expect(first == .apply(name: "newYear"))
    #expect(second == .wait)
    #expect(third == .wait)

    let whileApplying = decision.resolve(environment: environment())
    #expect(whileApplying.latest == nil)
    #expect(decision.hasPending)

    decision.finishApply()
    let resolution = decision.resolve(environment: environment(current: "newYear"))

    #expect(resolution.superseded == [2])
    #expect(resolution.latest?.reply == 3)
    #expect(resolution.latest?.outcome == .apply(name: nil))
  }

  @Test func resolveWithoutPendingReturnsNothing() {
    var decision = Decision()
    let resolution = decision.resolve(environment: environment())
    #expect(resolution.superseded.isEmpty)
    #expect(resolution.latest == nil)
  }
}
