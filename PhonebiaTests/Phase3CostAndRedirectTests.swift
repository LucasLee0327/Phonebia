import Foundation
import SQLite3
import XCTest
import ZIPFoundation
@testable import Phonebia

final class Phase3CostAndRedirectTests: XCTestCase {
    func testRFC4180CSVWithQuotedCommasNewlinesAndBig5Encoding() throws {
        let csvText = [
            "\"Front\",\"Back\"",
            "\"Beta-blockers, \"\"non-selective\"\"\",\"Line 1: Propranolol\nLine 2: Nadolol\"",
            "\"ACE inhibitor\",\"Lisinopril\"",
            "\"ACE inhibitor\",\"Lisinopril\""
        ].joined(separator: "\n")
        let utf8Result = try FlashcardImporter.parseCSVData(Data(csvText.utf8), deckName: "Pharmacology")
        XCTAssertEqual(utf8Result.cards.count, 2)
        XCTAssertEqual(utf8Result.skippedDuplicates, 1)
        XCTAssertEqual(utf8Result.cards[0].front, "Beta-blockers, \"non-selective\"")
        XCTAssertTrue(utf8Result.cards[0].back.contains("Line 1: Propranolol\nLine 2: Nadolol"))

        // Traditional Chinese Big5 / CP950 CSV (Windows Excel export)
        let big5CSV = "正面,背面\r\n心房顫動,第一線治療考量速率控制與抗凝血\r\n"
        let big5Enc = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(
                CFStringEncoding(CFStringEncodings.big5_HKSCS_1999.rawValue)
            )
        )
        guard let big5Data = big5CSV.data(using: big5Enc) else {
            XCTFail("Failed to encode Big5 test fixture")
            return
        }
        let big5Result = try FlashcardImporter.parseCSVData(big5Data, deckName: "內科")
        XCTAssertEqual(big5Result.cards.count, 1)
        XCTAssertEqual(big5Result.cards[0].front, "心房顫動")
        XCTAssertEqual(big5Result.cards[0].back, "第一線治療考量速率控制與抗凝血")
    }

    func testMarkdownAndDelimitedTextParsingWithHTMLStrippingAndDedup() throws {
        let md = [
            "# Cardiology Notes",
            "Troponin I :: Myocardial injury marker",
            "BNP >> Heart failure biomarker",
            "Troponin I :: Myocardial injury marker",
            "Q: 什麼是 Beck's triad？",
            "A: 低血壓、頸靜脈怒張、心音低沉"
        ].joined(separator: "\n")
        let mdResult = try FlashcardImporter.parseMarkdown(md, deckName: "Obsidian Cardio")
        XCTAssertEqual(mdResult.cards.count, 3)
        XCTAssertEqual(mdResult.skippedDuplicates, 1)
        XCTAssertEqual(mdResult.cards[2].front, "什麼是 Beck's triad？")
        XCTAssertEqual(mdResult.cards[2].back, "低血壓、頸靜脈怒張、心音低沉")

        let txt = [
            "#separator:tab",
            "#html:true",
            "<b>Metformin</b>[sound:met.mp3]\tFirst-line T2DM<br>Avoid if eGFR &lt; 30",
            "<b>Metformin</b>\tFirst-line T2DM<br>Avoid if eGFR &lt; 30"
        ].joined(separator: "\n")
        let txtResult = try FlashcardImporter.parseDelimitedText(txt, delimiter: nil, deckName: "Endocrine")
        XCTAssertEqual(txtResult.cards.count, 1)
        XCTAssertEqual(txtResult.skippedDuplicates, 1)
        XCTAssertEqual(txtResult.cards[0].front, "Metformin")
        XCTAssertEqual(txtResult.cards[0].back, "First-line T2DM\nAvoid if eGFR < 30")
    }

    func testAnkiAPKGSQLiteImportAndAnki21bErrorHandling() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("anki_test_\(UUID().uuidString)", isDirectory: true)
        let stagingDir = root.appendingPathComponent("staging", isDirectory: true)
        let mediaDestDir = root.appendingPathComponent("media_out", isDirectory: true)
        defer { try? fm.removeItem(at: root) }

        try fm.createDirectory(at: stagingDir, withIntermediateDirectories: true)

        // 1) Build valid collection.anki21 SQLite DB
        let dbURL = stagingDir.appendingPathComponent("collection.anki21")
        var db: OpaquePointer?
        XCTAssertEqual(sqlite3_open(dbURL.path, &db), SQLITE_OK)
        XCTAssertEqual(sqlite3_exec(db, "CREATE TABLE notes (guid TEXT, flds TEXT);", nil, nil, nil), SQLITE_OK)
        let insertSQL = [
            "INSERT INTO notes (guid, flds) VALUES",
            "('guid-1', '<img src=\"ecg.png\"> STEMI\u{001f}ST-elevation myocardial infarction'),",
            "('guid-1', '<img src=\"ecg.png\"> STEMI\u{001f}Duplicate row'),",
            "('guid-2', 'NSTEMI[sound:clip.mp3]\u{001f}Non-ST elevation MI');"
        ].joined(separator: "\n")
        XCTAssertEqual(sqlite3_exec(db, insertSQL, nil, nil, nil), SQLITE_OK)
        sqlite3_close(db)

        // Add media map + dummy image file
        try Data("{\"0\": \"ecg.png\"}".utf8).write(to: stagingDir.appendingPathComponent("media"))
        try Data([0x89, 0x50, 0x4E, 0x47]).write(to: stagingDir.appendingPathComponent("0"))

        let apkgURL = root.appendingPathComponent("Cardiology.apkg")
        try fm.zipItem(at: stagingDir, to: apkgURL, shouldKeepParent: false)

        let imported = try FlashcardImporter.importAnkiAPKG(from: apkgURL, mediaDestinationDirectory: mediaDestDir)
        XCTAssertEqual(imported.cards.count, 2)
        XCTAssertEqual(imported.skippedDuplicates, 1)
        XCTAssertEqual(imported.extractedMediaCount, 1)
        XCTAssertEqual(imported.cards[0].front, "STEMI")
        XCTAssertNotNil(imported.cards[0].frontImagePath)
        XCTAssertEqual(imported.cards[1].front, "NSTEMI")

        // 2) Test .anki21b (zstd) explicit error guidance
        let modernStaging = root.appendingPathComponent("modern_staging", isDirectory: true)
        try fm.createDirectory(at: modernStaging, withIntermediateDirectories: true)
        try Data("zstd_placeholder".utf8).write(to: modernStaging.appendingPathComponent("collection.anki21b"))
        let modernAPKG = root.appendingPathComponent("Modern.apkg")
        try fm.zipItem(at: modernStaging, to: modernAPKG, shouldKeepParent: false)

        XCTAssertThrowsError(try FlashcardImporter.importAnkiAPKG(from: modernAPKG)) { error in
            XCTAssertEqual(error as? FlashcardImportError, .unsupportedAnki21bFormat)
        }
    }

    func testSM2SchedulerIntervalsAndDuePrioritySorting() {
        let t0 = Date(timeIntervalSince1970: 1_797_300_000)
        var card = Flashcard(front: "Q", back: "A", dueAt: t0)

        card = SM2Scheduler.review(card: card, quality: 4, at: t0)
        XCTAssertEqual(card.repetitions, 1)
        XCTAssertEqual(card.intervalDays, 1)

        card = SM2Scheduler.review(card: card, quality: 4, at: t0.addingTimeInterval(86400))
        XCTAssertEqual(card.repetitions, 2)
        XCTAssertEqual(card.intervalDays, 6)

        card = SM2Scheduler.review(card: card, quality: 1, at: t0.addingTimeInterval(7 * 86400))
        XCTAssertEqual(card.repetitions, 0)
        XCTAssertEqual(card.intervalDays, 1)

        let dueCard = Flashcard(front: "Due", back: "Now", dueAt: t0.addingTimeInterval(-60))
        let futureCard = Flashcard(front: "Future", back: "Later", dueAt: t0.addingTimeInterval(3600))
        let deck = FlashcardDeck(name: "Test", sourceType: .manual, cards: [futureCard, dueCard])

        let ordered = SM2Scheduler.dueCardsFirst(from: [deck], limit: 2, at: t0)
        XCTAssertEqual(ordered.map { $0.card.front }, ["Due", "Future"])
    }

    @MainActor
    func testLearningRedirect180SecondThresholdAndDaily3Cap() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_redirect_test_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let target = LearningRedirectTarget(name: "Anki", urlScheme: "anki://", isEnabled: true)
        let service = LearningRedirectService.shared
        let t0 = Date(timeIntervalSince1970: 1_797_300_000)

        // < 180s -> tooShort, no bonus, does not redeem NG
        store.seizeTonightPosterAsNG(at: t0)
        service.beginRedirect(to: target, fromL3Breach: true, store: store, now: t0) { _ in }
        let shortOutcome = service.evaluateReturnOnActive(store: store, now: t0.addingTimeInterval(45))
        XCTAssertEqual(shortOutcome, .tooShort(elapsedSeconds: 45, requiredSeconds: 180))
        XCTAssertTrue(store.state.isTonightPosterSeizedNG)
        XCTAssertEqual(store.state.dailyDoubleBonusCount, 0)

        // >= 180s -> grants bonus & redeems L3 NG, capped at 3 per day
        for idx in 1...4 {
            let start = t0.addingTimeInterval(Double(idx) * 1000)
            if idx == 1 { store.seizeTonightPosterAsNG(at: start) }
            service.beginRedirect(to: target, fromL3Breach: idx == 1, store: store, now: start) { _ in }
            let outcome = service.evaluateReturnOnActive(store: store, now: start.addingTimeInterval(200))
            if idx <= 3 {
                XCTAssertEqual(
                    outcome,
                    .grantedDoubleBonus(targetName: "Anki", elapsedSeconds: 200, redeemedL3NG: idx == 1)
                )
            } else {
                XCTAssertEqual(
                    outcome,
                    .dailyBonusLimitReached(targetName: "Anki", elapsedSeconds: 200, redeemedL3NG: false)
                )
            }
        }
        XCTAssertFalse(store.state.isTonightPosterSeizedNG)
        XCTAssertEqual(store.state.dailyDoubleBonusCount, 3)
        XCTAssertEqual(store.state.totalDoubleBonusCredits, 3)
    }
}
