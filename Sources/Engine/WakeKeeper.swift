import Foundation
import IOKit.pwr_mgt
import Observation

@MainActor
@Observable
final class WakeKeeper {
    private(set) var activeMode: KeepMode?
    private(set) var activeDuration: KeepDuration?
    private(set) var remaining: TimeInterval = 0
    private(set) var lastError: String?

    @ObservationIgnored private var assertionIDs: [IOPMAssertionID] = []
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private var expiryDate: Date?

    var isActive: Bool { activeMode != nil }

    var remainingText: String {
        guard let activeDuration, activeDuration.seconds != nil else { return "" }
        return Duration.seconds(Int(remaining.rounded(.up))).formatted(.time(pattern: .minuteSecond))
    }

    func start(mode: KeepMode, duration: KeepDuration) {
        stopAssertions()
        lastError = nil
        let success: Bool
        switch mode {
        case .both:
            success = acquire("PreventUserIdleDisplaySleep") && acquire("PreventUserIdleSystemSleep")
        case .task:
            success = acquire("PreventUserIdleSystemSleep")
        case .display:
            success = acquire("PreventUserIdleDisplaySleep")
        }
        guard success else {
            stopAssertions()
            activeMode = nil
            activeDuration = nil
            remaining = 0
            lastError = "系统没有建立保持唤醒断言"
            return
        }
        activeMode = mode
        activeDuration = duration
        tickTask?.cancel()
        tickTask = nil
        if let seconds = duration.seconds {
            expiryDate = Date.now.addingTimeInterval(seconds)
            remaining = seconds
            tickTask = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(1))
                    guard !Task.isCancelled, let self else { return }
                    self.tick()
                }
            }
        } else {
            expiryDate = nil
            remaining = 0
        }
    }

    func stop() {
        stopAssertions()
        activeMode = nil
        activeDuration = nil
        expiryDate = nil
        remaining = 0
        tickTask?.cancel()
        tickTask = nil
        lastError = nil
    }

    private func tick() {
        guard let expiryDate else { return }
        let left = expiryDate.timeIntervalSinceNow
        if left <= 0 {
            stop()
        } else {
            remaining = left
        }
    }

    private func acquire(_ type: String) -> Bool {
        var id: IOPMAssertionID = 0
        let rc = IOPMAssertionCreateWithName(
            type as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "KeepAwake" as CFString,
            &id
        )
        guard rc == kIOReturnSuccess else { return false }
        assertionIDs.append(id)
        return true
    }

    private func stopAssertions() {
        for id in assertionIDs { IOPMAssertionRelease(id) }
        assertionIDs.removeAll()
    }

    deinit {
        tickTask?.cancel()
        for id in assertionIDs { IOPMAssertionRelease(id) }
    }
}
