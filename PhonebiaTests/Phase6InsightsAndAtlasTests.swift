import Foundation
import UIKit
import XCTest
@testable import Phonebia

final class Phase6InsightsAndAtlasTests: XCTestCase {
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

    func testAll15NanoBananaArtworksLoadCleanlyInCatalog() {
        XCTAssertEqual(PosterArtworkCatalog.allEntries.count, 15)
        XCTAssertEqual(Set(PosterArtworkCatalog.allAssetNames).count, 15)
        for entry in PosterArtworkCatalog.allEntries {
            XCTAssertNotNil(
                UIImage(named: entry.assetName),
                "Missing bundled Nano Banana poster asset: \(entry.assetName)"
            )
        }
    }

    func testPerformanceBasedDropSelectionPrioritizesUndiscoveredAndRespectsRarity() {
        let morningPick = PosterArtworkCatalog.selectAssetName(
            for: .kodakWarmDoc,
            rarity: .standard,
            matchedArchetypes: [.morningPremiere, .dailyStandard],
            discoveredAssets: [],
            dayKey: "2026-12-14"
        )
        XCTAssertEqual(morningPick, "poster_art_morning_espresso")

        let allStandardDiscovered = Set(
            PosterArtworkCatalog.allEntries.filter { $0.minRarity == .standard }.map(\.assetName)
        )
        let marathonFestival = PosterArtworkCatalog.selectAssetName(
            for: .kodakWarmDoc,
            rarity: .festivalSelect,
            matchedArchetypes: [.deepFocusMaster],
            discoveredAssets: allStandardDiscovered,
            dayKey: "2026-12-14"
        )
        XCTAssertEqual(marathonFestival, "poster_art_jazz_vinyl")

        let palmeMarathon = PosterArtworkCatalog.selectAssetName(
            for: .retroSpaceOpera,
            rarity: .palmeOr,
            matchedArchetypes: [.palmeMarathon],
            discoveredAssets: [],
            dayKey: "2026-12-14"
        )
        XCTAssertEqual(palmeMarathon, "poster_art_space_opera")
    }

    func testCinemaArchiveDiscoveredArtworksBackfillsFromLegacyPosters() throws {
        let legacyArchiveJSON = """
        {
          "dailiesCards": [],
          "posters": [
            {
              "dayKey": "2026-12-12",
              "title": "《舊版典藏》",
              "subtitle": "test",
              "directorCredit": "導演：你",
              "layoutTemplate": 1,
              "genreStyle": "kodakWarmDoc",
              "rarity": "silverPrint",
              "artworkAssetName": "poster_art_midnight_window",
              "focusMinutes": 50,
              "blockedCount": 2,
              "soberPercent": 96,
              "isSeizedNG": false
            },
            {
              "dayKey": "2026-12-13",
              "title": "《被扣押中》",
              "subtitle": "test",
              "directorCredit": "導演：你",
              "layoutTemplate": 2,
              "genreStyle": "nordicMinimal",
              "rarity": "standard",
              "artworkAssetName": "poster_art_nordic_fog",
              "focusMinutes": 20,
              "blockedCount": 1,
              "soberPercent": 90,
              "isSeizedNG": true
            }
          ]
        }
        """
        let decoded = try JSONDecoder().decode(CinemaArchiveState.self, from: Data(legacyArchiveJSON.utf8))
        XCTAssertTrue(decoded.discoveredArtworks.contains("poster_art_midnight_window"))
        XCTAssertFalse(decoded.discoveredArtworks.contains("poster_art_nordic_fog"))
    }

    func testAdaptiveInterventionEngineScoresCategoriesAndAppliesHighRiskHourBonus() {
        let appID = UUID()
        let base = makeDate(hour: 22, minute: 10)

        var history: [BreachEvent] = []
        // Roast has 4 clean stops (high score)
        for i in 0..<4 {
            history.append(
                BreachEvent(
                    appID: appID,
                    appName: "Instagram",
                    triggeredAt: base.addingTimeInterval(Double(i) * 5),
                    dismissedAt: base.addingTimeInterval(Double(i) * 5 + 8),
                    ruleTitle: "Night",
                    outcome: .dismissed,
                    escalationLevel: 2,
                    quoteCategoryRaw: WarningCopyCategory.roast.rawValue,
                    reboundedWithin30m: false
                )
            )
        }
        // Warning has 4 rebounds (numbed -> low score)
        for i in 0..<4 {
            history.append(
                BreachEvent(
                    appID: appID,
                    appName: "Instagram",
                    triggeredAt: base.addingTimeInterval(Double(i) * 10),
                    dismissedAt: base.addingTimeInterval(Double(i) * 10 + 40),
                    ruleTitle: "Night",
                    outcome: .escalatedToEmergency,
                    escalationLevel: 2,
                    quoteCategoryRaw: WarningCopyCategory.warning.rawValue,
                    reboundedWithin30m: true
                )
            )
        }

        let stats = AdaptiveInterventionEngine.categoryStats(from: history)
        let roastStat = stats.first { $0.category == .roast }
        let warningStat = stats.first { $0.category == .warning }
        XCTAssertNotNil(roastStat)
        XCTAssertNotNil(warningStat)
        XCTAssertGreaterThan(roastStat!.effectivenessScore, warningStat!.effectivenessScore)

        let bonusAt22 = AdaptiveInterventionEngine.adaptiveHourBonus(
            for: base,
            history: history,
            enabled: true,
            calendar: taipeiCalendar
        )
        let bonusAt10 = AdaptiveInterventionEngine.adaptiveHourBonus(
            for: makeDate(hour: 10, minute: 0),
            history: history,
            enabled: true,
            calendar: taipeiCalendar
        )
        XCTAssertEqual(bonusAt22, 1)
        XCTAssertEqual(bonusAt10, 0)

        let esc = EscalationEngine.registerBreach(
            state: EscalationState(),
            at: makeDate(hour: 22, minute: 30),
            calendar: taipeiCalendar,
            l4OptInEnabled: false,
            adaptiveBonus: bonusAt22
        )
        XCTAssertEqual(esc.effectiveLevel, 2)
    }

    @MainActor
    func testPhonebiaStoreMarks30MinuteReboundOnConsecutiveBreaches() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_rebound_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let app = store.state.monitoredApps[0]
        let t0 = makeDate(hour: 15, minute: 0)

        let firstID = store.recordBreachStart(
            app: app,
            ruleTitle: "Focus",
            escalationLevel: 1,
            quoteCategoryRaw: WarningCopyCategory.calmReminder.rawValue,
            soundProfileRaw: AlarmSoundProfile.classicAlarm.rawValue,
            at: t0
        )
        store.finalizeBreach(id: firstID, outcome: .dismissed, unlockMethod: "quickDismiss", dismissedAt: t0.addingTimeInterval(12))

        _ = store.recordBreachStart(
            app: app,
            ruleTitle: "Focus",
            escalationLevel: 2,
            quoteCategoryRaw: WarningCopyCategory.roast.rawValue,
            soundProfileRaw: AlarmSoundProfile.classicAlarm.rawValue,
            at: t0.addingTimeInterval(15 * 60)
        )

        let firstEvent = store.state.breachHistory.first { $0.id == firstID }
        XCTAssertEqual(firstEvent?.reboundedWithin30m, true)
        XCTAssertEqual(firstEvent?.unlockMethod, "quickDismiss")
    }

    func testBehaviorAnalyticsEngineComputesHotspotsFunnelDriftChronotypeAndYearInReview() {
        let app = MonitoredApp(name: "Instagram")
        let t0 = makeDate(hour: 22, minute: 15)

        let state = PhonebiaState(
            monitoredApps: [app],
            schedules: [],
            breachHistory: [
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: t0, ruleTitle: "深夜", outcome: .dismissed),
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: t0.addingTimeInterval(1200), ruleTitle: "深夜", outcome: .redirectedToStudy),
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: t0.addingTimeInterval(2400), ruleTitle: "深夜", outcome: .escalatedToEmergency)
            ],
            emergencyLogs: [
                EmergencyAuditLog(
                    appID: app.id,
                    appName: app.name,
                    reason: "回訊",
                    durationMinutes: 2,
                    cooldownWaitedSeconds: 30,
                    frictionMode: .holdButton,
                    wasOverQuota: false,
                    timestamp: t0
                )
            ],
            usageRecords: [
                AppUsageRecord(
                    appID: app.id,
                    appName: app.name,
                    openedAt: t0,
                    closedAt: t0.addingTimeInterval(600),
                    durationSeconds: 600,
                    intentPurpose: "回訊",
                    isEmergencyPass: true
                )
            ],
            completedFocusReels: [
                CompletedFocusReel(
                    title: "內科學導讀",
                    startedAt: makeDate(hour: 9, minute: 30),
                    endedAt: makeDate(hour: 10, minute: 15),
                    durationMinutes: 45,
                    completedNormally: true
                )
            ],
            totalDoubleBonusCredits: 1,
            cinemaArchive: CinemaArchiveState(discoveredArtworks: ["poster_art_kodak_study", "poster_art_morning_espresso"])
        )

        let hotspots = BehaviorAnalyticsEngine.computeTriggerHotspots(in: state, calendar: taipeiCalendar)
        XCTAssertEqual(hotspots.first?.startHour, 22)
        XCTAssertEqual(hotspots.first?.topAppName, "Instagram")
        XCTAssertFalse(hotspots.first?.hasCoveringSchedule ?? true)

        let funnel = BehaviorAnalyticsEngine.computeImpulseFunnel(in: state, at: t0, calendar: taipeiCalendar)
        XCTAssertEqual(funnel.totalTriggers, 3)
        XCTAssertEqual(funnel.studyRedirects, 1)
        XCTAssertEqual(funnel.emergencyPasses, 1)
        XCTAssertEqual(funnel.selfBrakeRate, 2.0 / 3.0, accuracy: 0.01)

        let drift = BehaviorAnalyticsEngine.computeHonestyDrift(in: state)
        XCTAssertEqual(drift.declaredMinutes, 2)
        XCTAssertEqual(drift.actualMinutes, 10)
        XCTAssertEqual(drift.overstayMinutes, 8)

        let chrono = BehaviorAnalyticsEngine.computeFocusChronotype(in: state, calendar: taipeiCalendar)
        XCTAssertEqual(chrono.totalReels, 1)
        XCTAssertEqual(chrono.completionRate, 1.0, accuracy: 0.01)
        XCTAssertTrue(chrono.bestTimeBandLabel.contains("上午"))

        let dividend = BehaviorAnalyticsEngine.computeLearningDividend(in: state)
        XCTAssertEqual(dividend.studyRedirectCount, 1)
        XCTAssertEqual(dividend.doubleBonusCredits, 1)

        let yearSummary = BehaviorAnalyticsEngine.buildYearInReview(in: state, at: t0, calendar: taipeiCalendar)
        XCTAssertEqual(yearSummary.year, 2026)
        XCTAssertEqual(yearSummary.totalFocusMinutes, 45)
        XCTAssertEqual(yearSummary.discoveredArtworkCount, 2)
        XCTAssertEqual(yearSummary.totalArtworkCount, 15)
    }

    func testRootTabHasFourTabsIncludingFestivalAndProfile() {
        XCTAssertEqual(RootTab.allCases.count, 4)
        XCTAssertEqual(RootTab.studio.title, "片場")
        XCTAssertEqual(RootTab.defense.title, "防線")
        XCTAssertEqual(RootTab.archive.title, "影展")
        XCTAssertEqual(RootTab.profile.title, "個人")
    }
}
