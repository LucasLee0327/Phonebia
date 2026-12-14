import Foundation
import XCTest
@testable import Phonebia

final class Phase1CinemaTests: XCTestCase {
    private var taipeiCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        return cal
    }

    @MainActor
    func testStartFilmingSessionActivatesQuickLockAndAutoNamesUntitledSession() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_filming_start_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let app = store.state.monitoredApps[0]
        let t0 = Date(timeIntervalSince1970: 1_797_300_000)

        let session = store.startFilmingSession(title: "   ", durationMinutes: 25, now: t0)
        XCTAssertEqual(session.title, "無題場次 #1")
        XCTAssertEqual(session.durationMinutes, 25)
        XCTAssertEqual(store.state.activeFocusSession?.id, session.id)
        XCTAssertEqual(store.state.cinemaProfile.defaultFilmingMinutes, 25)

        // Monitored app must be blocked while filming is active
        let decision = RuleEngine.evaluate(appID: app.id, in: store.state, at: t0.addingTimeInterval(60))
        XCTAssertTrue(decision.isBlocked)
        XCTAssertEqual(store.state.quickLock?.endsAt, session.targetEndAt)
    }

    @MainActor
    func testFilmingSessionExpiryRecordsCompletedReelAndUpdatesTodayFocusMetrics() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_filming_expiry_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let t0 = taipeiCalendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 14, minute: 0))!
        _ = store.startFilmingSession(title: "讀內科", durationMinutes: 45, now: t0)

        let afterEnd = t0.addingTimeInterval(45 * 60 + 1)
        store.pruneExpiredSessions(now: afterEnd, saveIfChanged: true)

        XCTAssertNil(store.state.activeFocusSession)
        XCTAssertNil(store.state.quickLock)
        XCTAssertEqual(store.state.completedFocusReels.count, 1)
        XCTAssertEqual(store.state.completedFocusReels.first?.title, "讀內科")
        XCTAssertEqual(store.state.completedFocusReels.first?.durationMinutes, 45)
        XCTAssertEqual(store.state.completedFocusReels.first?.completedNormally, true)
        XCTAssertEqual(RuleEngine.todayFocusMinutes(in: store.state, at: afterEnd, calendar: taipeiCalendar), 45)
        XCTAssertEqual(RuleEngine.todayFocusSessionCount(in: store.state, at: afterEnd, calendar: taipeiCalendar), 1)
    }

    @MainActor
    func testStopFilmingSessionEarlyRecordsOnlyWhenAtLeast60SecondsAndClearsQuickLock() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_filming_early_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let t0 = Date(timeIntervalSince1970: 1_797_300_000)

        // < 60s should NOT record a reel
        _ = store.startFilmingSession(title: "熱身", durationMinutes: 25, now: t0)
        let shortStop = store.stopFilmingSessionEarly(now: t0.addingTimeInterval(35))
        XCTAssertNil(shortStop)
        XCTAssertNil(store.state.activeFocusSession)
        XCTAssertNil(store.state.quickLock)
        XCTAssertTrue(store.state.completedFocusReels.isEmpty)

        // >= 60s SHOULD record elapsed minutes with completedNormally == false
        _ = store.startFilmingSession(title: "寫論文", durationMinutes: 60, now: t0)
        let validStop = store.stopFilmingSessionEarly(now: t0.addingTimeInterval(10 * 60 + 12))
        XCTAssertNotNil(validStop)
        XCTAssertEqual(validStop?.title, "寫論文")
        XCTAssertEqual(validStop?.durationMinutes, 10)
        XCTAssertEqual(validStop?.completedNormally, false)
        XCTAssertNil(store.state.quickLock)
    }

    func testFilmStripCalculatorLifeWeeksAndSoberRatio() {
        let now = taipeiCalendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 15, minute: 0))!
        let lived = FilmStripCalculator.livedWeeks(birthYear: 2002, now: now, calendar: taipeiCalendar)
        XCTAssertGreaterThan(lived, 1200)
        XCTAssertLessThan(lived, 1400)
        XCTAssertEqual(FilmStripCalculator.livedWeeks(birthYear: 1900, now: now, calendar: taipeiCalendar), 4000)
        XCTAssertEqual(FilmStripCalculator.livedWeeks(birthYear: 2030, now: now, calendar: taipeiCalendar), 0)

        let cleanState = PhonebiaState()
        XCTAssertEqual(RuleEngine.todaySoberRatio(in: cleanState, at: now, calendar: taipeiCalendar), 1.0, accuracy: 0.001)

        let appID = UUID()
        let distractedState = PhonebiaState(
            usageRecords: [
                AppUsageRecord(
                    appID: appID,
                    appName: "Instagram",
                    openedAt: now.addingTimeInterval(-3600),
                    closedAt: now,
                    durationSeconds: 3600
                )
            ]
        )
        let ratio = RuleEngine.todaySoberRatio(in: distractedState, at: now, calendar: taipeiCalendar)
        XCTAssertLessThan(ratio, 1.0)
        XCTAssertGreaterThan(ratio, 0.8)
    }

    func testBackwardCompatibleDecodeOfPhase0StateWithoutCinemaFields() throws {
        let phase0JSON = """
        {
          "schemaVersion": 3,
          "monitoredApps": [],
          "schedules": [],
          "emergencyConfig": {},
          "activePasses": [],
          "alarmSettings": {},
          "customSounds": [],
          "customMedia": [],
          "settingsLockEnabled": false,
          "breachHistory": [],
          "emergencyLogs": [],
          "lastSignedAt": "2026-12-14T08:00:00Z",
          "hasCompletedOnboarding": true
        }
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(PhonebiaState.self, from: Data(phase0JSON.utf8))
        XCTAssertEqual(decoded.schemaVersion, 3)
        XCTAssertNil(decoded.activeFocusSession)
        XCTAssertTrue(decoded.completedFocusReels.isEmpty)
        XCTAssertNil(decoded.cinemaProfile.userBirthYear)
        XCTAssertEqual(decoded.cinemaProfile.defaultFilmingMinutes, 25)
    }
}
