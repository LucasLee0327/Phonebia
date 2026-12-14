import AVFoundation
import Foundation
import XCTest
@testable import Phonebia

final class Phase2EscalationTests: XCTestCase {
    private var taipeiCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        return cal
    }

    private func makeDate(hour: Int, minute: Int) -> Date {
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 12
        comps.day = 14
        comps.hour = hour
        comps.minute = minute
        comps.second = 0
        return taipeiCalendar.date(from: comps)!
    }

    func testEscalationEngine30MinuteRollingAccumulationAndL4OptIn() {
        let t0 = makeDate(hour: 14, minute: 0)
        var state = EscalationState()

        let r1 = EscalationEngine.registerBreach(state: state, at: t0, calendar: taipeiCalendar, l4OptInEnabled: false)
        XCTAssertEqual(r1.effectiveLevel, 1)
        state = r1.updatedState

        let r2 = EscalationEngine.registerBreach(state: state, at: t0.addingTimeInterval(10 * 60), calendar: taipeiCalendar, l4OptInEnabled: false)
        XCTAssertEqual(r2.effectiveLevel, 2)
        state = r2.updatedState

        let r3 = EscalationEngine.registerBreach(state: state, at: t0.addingTimeInterval(20 * 60), calendar: taipeiCalendar, l4OptInEnabled: false)
        XCTAssertEqual(r3.effectiveLevel, 3)
        state = r3.updatedState

        // Without L4 opt-in, 4th breach stays capped at L3
        let r4NoOptIn = EscalationEngine.registerBreach(state: state, at: t0.addingTimeInterval(25 * 60), calendar: taipeiCalendar, l4OptInEnabled: false)
        XCTAssertEqual(r4NoOptIn.effectiveLevel, 3)

        // With L4 opt-in, 4th breach within 30m reaches L4
        let r4OptIn = EscalationEngine.registerBreach(state: state, at: t0.addingTimeInterval(25 * 60), calendar: taipeiCalendar, l4OptInEnabled: true)
        XCTAssertEqual(r4OptIn.effectiveLevel, 4)
    }

    func testEscalationEngineLateNightBoostBetween01And05() {
        let lateNight = makeDate(hour: 2, minute: 30)
        let daytime = makeDate(hour: 10, minute: 30)

        XCTAssertTrue(EscalationEngine.isLateNightBoostActive(at: lateNight, calendar: taipeiCalendar))
        XCTAssertFalse(EscalationEngine.isLateNightBoostActive(at: daytime, calendar: taipeiCalendar))

        let r1 = EscalationEngine.registerBreach(state: EscalationState(), at: lateNight, calendar: taipeiCalendar, l4OptInEnabled: false)
        XCTAssertEqual(r1.effectiveLevel, 2)

        let r2 = EscalationEngine.registerBreach(state: r1.updatedState, at: lateNight.addingTimeInterval(300), calendar: taipeiCalendar, l4OptInEnabled: true)
        XCTAssertEqual(r2.effectiveLevel, 3)
    }

    func testEscalationEngine60MinuteCleanDecay() {
        let t0 = makeDate(hour: 15, minute: 0)
        let state = EscalationState(
            currentLevel: 3,
            lastBreachAt: t0,
            lastLevelDecayAt: t0,
            recentBreachTimestamps: [t0]
        )

        XCTAssertEqual(EscalationEngine.decayedLevel(for: state, at: t0.addingTimeInterval(59 * 60)), 3)
        XCTAssertEqual(EscalationEngine.decayedLevel(for: state, at: t0.addingTimeInterval(60 * 60)), 2)
        XCTAssertEqual(EscalationEngine.decayedLevel(for: state, at: t0.addingTimeInterval(120 * 60)), 1)
        XCTAssertEqual(EscalationEngine.decayedLevel(for: state, at: t0.addingTimeInterval(180 * 60)), 0)

        let decayedState = EscalationEngine.applyingDecay(to: state, at: t0.addingTimeInterval(125 * 60))
        XCTAssertEqual(decayedState.currentLevel, 1)
        XCTAssertTrue(decayedState.recentBreachTimestamps.isEmpty)
    }

    func testEscalationEngine30SecondBackgroundLeaveSettlement() {
        let leftAt = makeDate(hour: 16, minute: 0)
        XCTAssertFalse(EscalationEngine.shouldSettleBackgroundLeave(leftAt: leftAt, returnedAt: leftAt.addingTimeInterval(29)))
        XCTAssertTrue(EscalationEngine.shouldSettleBackgroundLeave(leftAt: leftAt, returnedAt: leftAt.addingTimeInterval(30)))
    }

    func testAudioRouteDetectorHeadphonesAndCrossMidnightQuietHours() {
        let quiet = QuietHoursConfig(isEnabled: true, startMinute: 23 * 60, endMinute: 7 * 60)
        let nightTime = makeDate(hour: 23, minute: 30)
        let earlyMorning = makeDate(hour: 6, minute: 15)
        let noon = makeDate(hour: 12, minute: 0)

        XCTAssertTrue(quiet.contains(date: nightTime, calendar: taipeiCalendar))
        XCTAssertTrue(quiet.contains(date: earlyMorning, calendar: taipeiCalendar))
        XCTAssertFalse(quiet.contains(date: noon, calendar: taipeiCalendar))

        XCTAssertTrue(AudioRouteDetector.isPrivateAudioRoute(portTypes: [.bluetoothA2DP]))
        XCTAssertFalse(AudioRouteDetector.isPrivateAudioRoute(portTypes: [.builtInSpeaker]))

        let headphoneMode = AudioRouteDetector.resolveDetonationMode(
            isHeadphoneConnected: true,
            headphoneAutoSilentHaptic: true,
            quietHours: quiet,
            at: noon,
            calendar: taipeiCalendar
        )
        XCTAssertTrue(headphoneMode.isSilentHapticOnly)

        let quietMode = AudioRouteDetector.resolveDetonationMode(
            isHeadphoneConnected: false,
            headphoneAutoSilentHaptic: true,
            quietHours: quiet,
            at: nightTime,
            calendar: taipeiCalendar
        )
        XCTAssertTrue(quietMode.isSilentHapticOnly)

        let normalMode = AudioRouteDetector.resolveDetonationMode(
            isHeadphoneConnected: false,
            headphoneAutoSilentHaptic: true,
            quietHours: quiet,
            at: noon,
            calendar: taipeiCalendar
        )
        XCTAssertEqual(normalMode, .acousticAndVisual)
    }

    @MainActor
    func testTonightPosterNGSeizeAndRedeemFlow() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_ng_seize_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        XCTAssertFalse(store.state.isTonightPosterSeizedNG)

        let now = makeDate(hour: 21, minute: 0)
        store.seizeTonightPosterAsNG(at: now)
        XCTAssertTrue(store.state.isTonightPosterSeizedNG)
        XCTAssertEqual(store.state.tonightPosterSeizedAt, now)

        store.redeemTonightPosterNG()
        XCTAssertFalse(store.state.isTonightPosterSeizedNG)
        XCTAssertNil(store.state.tonightPosterSeizedAt)
    }
}
