import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
import XCTest
@testable import Phonebia

final class Phase7DarkroomGachaTests: XCTestCase {
    private var taipeiCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        return cal
    }

    private func makeDate(year: Int = 2026, month: Int = 12, day: Int = 15, hour: Int, minute: Int = 0) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = hour
        comps.minute = minute
        comps.second = 0
        return taipeiCalendar.date(from: comps)!
    }

    func testStableHashIsDeterministicAcrossCalls() {
        let a = PosterEngine.stableHash("dawn_study::2026-12-15::42")
        let b = PosterEngine.stableHash("dawn_study::2026-12-15::42")
        let c = PosterEngine.stableHash("midnight_neon::2026-12-15::42")
        XCTAssertEqual(a, b)
        XCTAssertNotEqual(a, c)
    }

    func testEquivalentExposureIncludesFocusAndStudyRedirectBonuses() {
        let now = makeDate(hour: 22, minute: 0)
        var state = PhonebiaState.seededDefault(now: now)
        state.completedFocusReels = [
            CompletedFocusReel(
                title: "病理學精讀",
                startedAt: now.addingTimeInterval(-3600),
                endedAt: now.addingTimeInterval(-1800),
                durationMinutes: 30,
                completedNormally: true
            )
        ]
        state.dailyDoubleBonusDate = now
        state.dailyDoubleBonusCount = 2

        let eq = PosterEngine.equivalentExposureMinutes(in: state, at: now, calendar: taipeiCalendar)
        // 30m focus + 2 * 15m redirect credit = 60m
        XCTAssertEqual(eq, 60)
    }

    func testRarityOddsScaleWithExposureAndTriggerPityThresholds() {
        let low = PosterEngine.rarityOdds(
            equivalentMinutes: 15,
            streakDays: 0,
            daysSinceFestivalOrHigher: 0,
            daysSincePalmeOr: 0,
            redeemedComebackToday: false
        )
        XCTAssertFalse(low.pityTriggered)
        XCTAssertGreaterThan(low.percentage(for: .standard), low.percentage(for: .palmeOr))

        let high = PosterEngine.rarityOdds(
            equivalentMinutes: 120,
            streakDays: 7,
            daysSinceFestivalOrHigher: 0,
            daysSincePalmeOr: 0,
            redeemedComebackToday: false
        )
        XCTAssertGreaterThan(high.percentage(for: .palmeOr), low.percentage(for: .palmeOr))
        XCTAssertGreaterThan(high.percentage(for: .festivalSelect), low.percentage(for: .festivalSelect))

        let festivalPity = PosterEngine.rarityOdds(
            equivalentMinutes: 20,
            streakDays: 0,
            daysSinceFestivalOrHigher: 6,
            daysSincePalmeOr: 6,
            redeemedComebackToday: false
        )
        XCTAssertTrue(festivalPity.pityTriggered)
        XCTAssertEqual(festivalPity.percentage(for: .standard), 0, accuracy: 0.001)
        XCTAssertEqual(festivalPity.percentage(for: .silverPrint), 0, accuracy: 0.001)

        let palmePity = PosterEngine.rarityOdds(
            equivalentMinutes: 20,
            streakDays: 0,
            daysSinceFestivalOrHigher: 6,
            daysSincePalmeOr: 14,
            redeemedComebackToday: false
        )
        XCTAssertTrue(palmePity.pityTriggered)
        XCTAssertEqual(palmePity.percentage(for: .palmeOr), 40.0, accuracy: 0.001)
        XCTAssertGreaterThan(palmePity.percentage(for: .palmeOr), festivalPity.percentage(for: .palmeOr))

        let rolled = PosterEngine.drawRarity(odds: palmePity, isSeizedNG: false, seed: 99, randomUnit: 0.9)
        XCTAssertEqual(rolled, .palmeOr)

        let ngRolled = PosterEngine.drawRarity(odds: palmePity, isSeizedNG: true, seed: 99, randomUnit: 0.5)
        XCTAssertEqual(ngRolled, .standard)
    }

    func testLayoutSelectionMatchesRarityCraftsmanshipBrackets() {
        let stdLayout = PosterEngine.selectLayoutTemplate(for: .standard, avoiding: nil, seed: 1)
        XCTAssertTrue([.criterionClassic, .anamorphicWidescreen].contains(stdLayout.canonicalLayout))

        let silverLayout = PosterEngine.selectLayoutTemplate(for: .silverPrint, avoiding: nil, seed: 2)
        XCTAssertTrue([.swissGalleryMatting, .taipeiVerticalSpine, .criterionClassic].contains(silverLayout.canonicalLayout))

        let festivalLayout = PosterEngine.selectLayoutTemplate(for: .festivalSelect, avoiding: nil, seed: 3)
        XCTAssertTrue([.premiereTicketStub, .swissGalleryMatting, .anamorphicWidescreen].contains(festivalLayout.canonicalLayout))

        let palmeLayout = PosterEngine.selectLayoutTemplate(for: .palmeOr, avoiding: nil, seed: 4)
        XCTAssertTrue([.imaxPalmeEdition, .premiereTicketStub].contains(palmeLayout.canonicalLayout))
        XCTAssertEqual(palmeLayout.canonicalLayout, .imaxPalmeEdition)
    }

    @MainActor
    func testOneOfOneDailyLockAndMidnightNGReset() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_gacha_lock_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let day1Evening = makeDate(day: 15, hour: 21, minute: 30)
        _ = store.startFilmingSession(title: "神經解剖學", durationMinutes: 45, now: day1Evening.addingTimeInterval(-3600))
        store.pruneExpiredSessions(now: day1Evening, saveIfChanged: true)

        let firstDraw = store.developTonightPoster(useWeightedGacha: true, at: day1Evening, calendar: taipeiCalendar, randomUnit: 0.35)
        let lockedRetry = store.developTonightPoster(useWeightedGacha: true, at: day1Evening.addingTimeInterval(600), calendar: taipeiCalendar, randomUnit: 0.99)

        XCTAssertEqual(firstDraw.id, lockedRetry.id)
        XCTAssertEqual(firstDraw.title, lockedRetry.title)
        XCTAssertEqual(store.state.cinemaArchive.posters.filter { $0.dayKey == firstDraw.dayKey }.count, 1)

        // L3 violation seizes Day 1 poster as NG
        store.seizeTonightPosterAsNG(at: day1Evening)
        XCTAssertTrue(store.state.isTonightPosterCurrentlySeized(at: day1Evening, calendar: taipeiCalendar))

        // Crossing midnight auto-releases the NG seal so Day 2 opens clean
        let day2Morning = makeDate(day: 16, hour: 8, minute: 15)
        XCTAssertFalse(store.state.isTonightPosterCurrentlySeized(at: day2Morning, calendar: taipeiCalendar))
        store.pruneExpiredSessions(now: day2Morning, saveIfChanged: true)
        XCTAssertFalse(store.state.isTonightPosterSeizedNG)

        let day2Poster = store.developTonightPoster(useWeightedGacha: true, at: day2Morning, calendar: taipeiCalendar, randomUnit: 0.45)
        XCTAssertFalse(day2Poster.isSeizedNG)
        XCTAssertNotEqual(day2Poster.dayKey, firstDraw.dayKey)
    }

    func testAlarmSettingsCoexistenceAndLegacyThemeDecoding() throws {
        let coexisting = AlarmSettings(
            theme: .clinicalAudit,
            customBackdropEnabled: true,
            extremeRedWashEnabled: true
        )
        let encoded = try JSONEncoder().encode(coexisting)
        let decodedCoexisting = try JSONDecoder().decode(AlarmSettings.self, from: encoded)
        XCTAssertTrue(decodedCoexisting.customBackdropEnabled)
        XCTAssertTrue(decodedCoexisting.extremeRedWashEnabled)

        let legacyRedJSON = Data(#"{"theme":"redAlert"}"#.utf8)
        let decodedLegacyRed = try JSONDecoder().decode(AlarmSettings.self, from: legacyRedJSON)
        XCTAssertFalse(decodedLegacyRed.customBackdropEnabled)
        XCTAssertTrue(decodedLegacyRed.extremeRedWashEnabled)

        let legacyCustomJSON = Data(#"{"theme":"customMedia"}"#.utf8)
        let decodedLegacyCustom = try JSONDecoder().decode(AlarmSettings.self, from: legacyCustomJSON)
        XCTAssertTrue(decodedLegacyCustom.customBackdropEnabled)
        XCTAssertFalse(decodedLegacyCustom.extremeRedWashEnabled)
    }

    func testRemoteManifestDecodingAndBundledEntryLookup() throws {
        let sampleJSON = Data("""
        {
          "schemaVersion": 1,
          "version": "1.0.0",
          "baseImageURL": "https://raw.githubusercontent.com/LucasLee0327/Phonebia-posters/main/dist/images/",
          "themes": [
            {
              "id": "dawn_study",
              "displayName": "晨光與書房",
              "englishTag": "DAWN STUDY",
              "description": "Warm lamp light",
              "bgTopHex": "1B1510",
              "bgBottomHex": "0A0806",
              "accentHex": "D9A74A",
              "secondaryAccentHex": "68A691",
              "inkHex": "F2ECE1"
            }
          ],
          "artworks": [
            {
              "id": "s01_dawn_greenhouse",
              "catalogNumber": 16,
              "season": 1,
              "themeID": "dawn_study",
              "minRarity": "standard",
              "moodTitle": "晨霧溫室玻璃房",
              "poeticTitleZH": "雨氣散盡之前的玻璃花房",
              "poeticTitleEN": "GREENHOUSE BEFORE THE RAIN CLEARS",
              "fileName": "s01_dawn_greenhouse.jpg",
              "topScrim": 0.36,
              "bottomScrim": 0.54,
              "isLightTop": false
            }
          ]
        }
        """.utf8)

        let manifest = try RemotePosterAtlasService.decodeManifest(from: sampleJSON)
        XCTAssertEqual(manifest.schemaVersion, 1)
        XCTAssertEqual(manifest.themes.first?.id, "dawn_study")
        XCTAssertEqual(manifest.artworks.first?.id, "s01_dawn_greenhouse")
        XCTAssertEqual(manifest.artworks.first?.minRarity, .standard)
        XCTAssertEqual(PosterArtworkCatalog.allEntries.count, 15)
    }

    @MainActor
    func testPoeticTitlesAvoidThirtyDayRepetition() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_titles_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        var seenTitles: [String] = []
        for offset in 0..<10 {
            let day = makeDate(day: 1 + offset, hour: 21, minute: 30)
            let poster = store.developTonightPoster(useWeightedGacha: true, at: day, calendar: taipeiCalendar)
            seenTitles.append(poster.title)
        }
        XCTAssertEqual(Set(seenTitles).count, seenTitles.count)
    }

    #if canImport(UIKit)
    @MainActor
    func testPosterCanvasViewRendersVerticalSpineAndAllCanonicalLayoutsOnIOS18() {
        let cases: [(title: String, layout: PosterLayoutTemplate, rarity: PosterRarity)] = [
            ("《靜默海岸》", .boldTypographicFullbleed, .silverPrint),
            ("《內科學導讀的勝利》", .boldTypographicFullbleed, .silverPrint),
            ("《晨光與書房》", .swissGridEditorial, .silverPrint),
            ("《首映票根之夜》", .archivalTicketStub, .festivalSelect),
            ("《金棕櫚特映》", .festivalLaurelSpotlight, .palmeOr)
        ]

        for testCase in cases {
            let poster = CinemaPoster(
                dayKey: "2026-12-19",
                title: testCase.title,
                englishTitle: "TEST SCREENING",
                subtitle: "iOS 18 layout rendering regression check.",
                directorCredit: "DIRECTOR: TEST",
                layoutTemplate: testCase.layout,
                genreStyle: .kodakWarmDoc,
                rarity: testCase.rarity,
                artworkAssetName: nil,
                focusMinutes: 45,
                blockedCount: 3,
                soberPercent: 96
            )
            let renderer = ImageRenderer(
                content: PosterCanvasView(poster: poster, mode: .detailPreview)
                    .frame(width: 320, height: 568)
            )
            renderer.scale = 1.0
            XCTAssertNotNil(
                renderer.uiImage,
                "Expected PosterCanvasView to render for \(testCase.title) (\(testCase.layout))"
            )
        }
    }
    #endif
}
