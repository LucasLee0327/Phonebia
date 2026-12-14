import Foundation
import XCTest
@testable import Phonebia

final class Phase4PosterEngineTests: XCTestCase {
    private var taipeiCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        return cal
    }

    private func makeDate(year: Int = 2026, month: Int = 12, day: Int = 14, hour: Int, minute: Int = 0) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = hour
        comps.minute = minute
        comps.second = 0
        return taipeiCalendar.date(from: comps)!
    }

    @MainActor
    func testAllTenPosterLayoutTemplatesGenerateValidPostersAndAvoidImmediateRepeat() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_poster_10_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let now = makeDate(hour: 21, minute: 30)
        _ = store.startFilmingSession(title: "藥理學", durationMinutes: 45, now: now.addingTimeInterval(-3600))
        store.pruneExpiredSessions(now: now, saveIfChanged: true)

        for template in PosterLayoutTemplate.allCases {
            let poster = PosterEngine.generateNightlyPoster(
                in: store.state,
                preferredTemplate: template,
                at: now,
                calendar: taipeiCalendar
            )
            XCTAssertEqual(poster.layoutTemplate, template)
            XCTAssertFalse(poster.title.isEmpty)
            XCTAssertFalse(poster.subtitle.isEmpty)
            XCTAssertTrue(poster.directorCredit.contains("45 分鐘"))
        }

        let first = store.developTonightPoster(at: now, calendar: taipeiCalendar)
        let nextDay = makeDate(day: 15, hour: 21, minute: 30)
        let second = store.developTonightPoster(at: nextDay, calendar: taipeiCalendar)
        XCTAssertNotEqual(first.layoutTemplate, second.layoutTemplate)
    }

    func testConditionalStyleUnlocksForMidnightNeonIMAXFrenchNewWaveAndSpaceOpera() {
        let app = MonitoredApp(
            name: "Instagram",
            createdAt: makeDate(day: 1, hour: 8)
        )
        let day14Morning = makeDate(day: 14, hour: 4, minute: 0)

        // 1) Midnight Neon: clean 00:00-03:00 after 03:00
        let cleanMidnightState = PhonebiaState(monitoredApps: [app])
        let unlocked1 = PosterEngine.evaluateUnlockedStyles(in: cleanMidnightState, at: day14Morning, calendar: taipeiCalendar)
        XCTAssertTrue(unlocked1.contains(.midnightNeon))
        XCTAssertTrue(unlocked1.contains(.imaxGold)) // created Dec 1 -> 14d streak >= 7

        // Breach at 01:30 blocks midnightNeon for that day
        let breachedMidnightState = PhonebiaState(
            monitoredApps: [app],
            breachHistory: [
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: makeDate(day: 14, hour: 1, minute: 30), ruleTitle: "深夜", outcome: .dismissed)
            ]
        )
        let unlocked2 = PosterEngine.evaluateUnlockedStyles(in: breachedMidnightState, at: day14Morning, calendar: taipeiCalendar)
        XCTAssertFalse(unlocked2.contains(.midnightNeon))

        // 2) French New Wave: >= 5 study redirects
        let redirects = (0..<5).map { idx in
            BreachEvent(
                appID: app.id,
                appName: app.name,
                triggeredAt: day14Morning.addingTimeInterval(Double(idx) * 60),
                ruleTitle: "Focus",
                outcome: .redirectedToStudy
            )
        }
        let redirectState = PhonebiaState(monitoredApps: [app], breachHistory: redirects)
        XCTAssertTrue(PosterEngine.evaluateUnlockedStyles(in: redirectState, at: day14Morning, calendar: taipeiCalendar).contains(.frenchNewWave))

        // 3) Retro Space Opera: >= 600 focus minutes
        let reels = (0..<10).map { idx in
            CompletedFocusReel(
                title: "Session \(idx)",
                startedAt: day14Morning.addingTimeInterval(Double(idx) * 3600),
                endedAt: day14Morning.addingTimeInterval(Double(idx) * 3600 + 3600),
                durationMinutes: 60,
                completedNormally: true
            )
        }
        let spaceState = PhonebiaState(monitoredApps: [app], completedFocusReels: reels)
        XCTAssertTrue(PosterEngine.evaluateUnlockedStyles(in: spaceState, at: day14Morning, calendar: taipeiCalendar).contains(.retroSpaceOpera))
    }

    @MainActor
    func testDailiesCardEligibilityAndClaimIdempotency() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_dailies_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let morning = makeDate(hour: 10, minute: 0)
        let afternoon = makeDate(hour: 13, minute: 0)

        _ = store.startFilmingSession(title: "晨間閱讀", durationMinutes: 25, now: morning)
        store.pruneExpiredSessions(now: morning.addingTimeInterval(26 * 60), saveIfChanged: true)

        // Before 12:00 -> not eligible yet
        XCTAssertFalse(PosterEngine.canClaimDailies(in: store.state, at: morning.addingTimeInterval(30 * 60), calendar: taipeiCalendar))

        // After 12:00 -> eligible & idempotent
        XCTAssertTrue(PosterEngine.canClaimDailies(in: store.state, at: afternoon, calendar: taipeiCalendar))
        let card = store.claimTodayDailiesCard(at: afternoon, calendar: taipeiCalendar)
        XCTAssertNotNil(card)
        XCTAssertEqual(card?.focusMinutes, 25)
        XCTAssertFalse(PosterEngine.canClaimDailies(in: store.state, at: afternoon, calendar: taipeiCalendar))
        XCTAssertNil(store.claimTodayDailiesCard(at: afternoon, calendar: taipeiCalendar))
    }

    @MainActor
    func testNightlyPosterSeizedNGAndRedemptionRevealsPosterWithoutDestruction() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_poster_ng_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let evening = makeDate(hour: 21, minute: 0)

        let developed = store.developTonightPoster(at: evening, calendar: taipeiCalendar)
        XCTAssertFalse(developed.isSeizedNG)

        store.seizeTonightPosterAsNG(at: evening)
        XCTAssertTrue(store.state.isTonightPosterSeizedNG)
        XCTAssertEqual(store.state.cinemaArchive.posters.count, 1)
        XCTAssertEqual(store.state.cinemaArchive.posters.first?.isSeizedNG, true)

        store.redeemTonightPosterNG()
        XCTAssertFalse(store.state.isTonightPosterSeizedNG)
        XCTAssertEqual(store.state.cinemaArchive.posters.count, 1)
        XCTAssertEqual(store.state.cinemaArchive.posters.first?.isSeizedNG, false)
        XCTAssertNotNil(store.state.cinemaArchive.posters.first?.redeemedAt)
    }
}
