import Foundation
import XCTest
@testable import Phonebia

final class Phase0FoundationTests: XCTestCase {
    @MainActor
    func testV1AndV2StateDecodeAndUpgradeToV3PreservingAllData() throws {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_v1_upgrade_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let legacyJSON = """
        {
          "schemaVersion": 1,
          "monitoredApps": [
            {
              "id": "11111111-1111-1111-1111-111111111111",
              "name": "Instagram",
              "urlScheme": "instagram://",
              "symbolName": "camera.aperture",
              "accentHex": "#E1306C",
              "isEnabled": true,
              "strictness": "strict",
              "shortcutConfigured": true,
              "createdAt": "2026-12-01T10:00:00Z"
            }
          ],
          "schedules": [],
          "emergencyConfig": {
            "cooldownSeconds": 15
          },
          "activePasses": [],
          "alarmSettings": {
            "theme": "customMedia",
            "soundProfile": "customAudio"
          },
          "customSounds": [
            {
              "id": "22222222-2222-2222-2222-222222222222",
              "name": "My Roast",
              "fileName": "roast.m4a",
              "source": "recorded",
              "durationSeconds": 4.5,
              "createdAt": "2026-12-01T10:00:00Z"
            }
          ],
          "customMedia": [
            {
              "id": "33333333-3333-3333-3333-333333333333",
              "name": "Meme",
              "fileName": "meme.gif",
              "isGIF": true,
              "createdAt": "2026-12-01T10:00:00Z"
            }
          ],
          "settingsPasscodeHash": "abcdef123456",
          "settingsLockEnabled": true,
          "breachHistory": [],
          "emergencyLogs": [
            {
              "id": "44444444-4444-4444-4444-444444444444",
              "appID": "11111111-1111-1111-1111-111111111111",
              "appName": "Instagram",
              "reason": "Work reply",
              "durationMinutes": 5,
              "cooldownWaitedSeconds": 15,
              "frictionMode": "holdButton",
              "wasOverQuota": false,
              "timestamp": "2026-12-02T10:00:00Z"
            }
          ],
          "lastSignedAt": "2026-12-05T10:00:00Z",
          "hasCompletedOnboarding": true
        }
        """

        try Data(legacyJSON.utf8).write(to: tempURL, options: [.atomic])
        let store = PhonebiaStore(fileURL: tempURL)

        XCTAssertEqual(store.state.schemaVersion, 3)
        XCTAssertEqual(store.state.monitoredApps.first?.name, "Instagram")
        XCTAssertEqual(store.state.customSounds.first?.fileName, "roast.m4a")
        XCTAssertEqual(store.state.customMedia.first?.fileName, "meme.gif")
        XCTAssertEqual(store.state.settingsPasscodeHash, "abcdef123456")
        XCTAssertTrue(store.state.settingsLockEnabled)
        XCTAssertEqual(store.state.emergencyLogs.first?.fromActiveBreach, false)
        XCTAssertEqual(store.state.escalationState.currentLevel, 0)
        XCTAssertNil(store.state.activeTrackedSession)
        XCTAssertTrue(store.state.usageRecords.isEmpty)

        // Verify upgraded v3 schema was persisted back to disk
        let reloadedData = try Data(contentsOf: tempURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let persisted = try decoder.decode(PhonebiaState.self, from: reloadedData)
        XCTAssertEqual(persisted.schemaVersion, 3)
    }

    func testAppGroupContainerFallbackAndIdempotentOneWayMigration() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("phonebia_group_test_\(UUID().uuidString)", isDirectory: true)
        let legacyDir = root.appendingPathComponent("Legacy", isDirectory: true)
        let groupRoot = root.appendingPathComponent("AppGroup", isDirectory: true)
        defer { try? fm.removeItem(at: root) }

        try fm.createDirectory(at: legacyDir.appendingPathComponent("CustomSounds", isDirectory: true), withIntermediateDirectories: true)
        try fm.createDirectory(at: legacyDir.appendingPathComponent("CustomMedia", isDirectory: true), withIntermediateDirectories: true)

        let legacyStateURL = legacyDir.appendingPathComponent(AppGroupContainer.stateFileName)
        let legacySoundURL = legacyDir.appendingPathComponent("CustomSounds/voice.m4a")
        let legacyMediaURL = legacyDir.appendingPathComponent("CustomMedia/meme.gif")
        try Data("LEGACY_STATE".utf8).write(to: legacyStateURL)
        try Data("SOUND_BYTES".utf8).write(to: legacySoundURL)
        try Data("MEDIA_BYTES".utf8).write(to: legacyMediaURL)

        // 1) SideStore nil fallback
        XCTAssertFalse(AppGroupContainer.isUsingAppGroup(fileManager: fm, groupURLProvider: { _ in nil }))
        let fallbackURL = AppGroupContainer.stateFileURL(
            fileManager: fm,
            groupURLProvider: { _ in nil },
            legacyDirectoryOverride: legacyDir
        )
        XCTAssertEqual(fallbackURL.standardizedFileURL, legacyStateURL.standardizedFileURL)

        // 2) One-way migration when App Group URL is available
        XCTAssertTrue(AppGroupContainer.isUsingAppGroup(fileManager: fm, groupURLProvider: { _ in groupRoot }))
        let migratedStateURL = AppGroupContainer.stateFileURL(
            fileManager: fm,
            groupURLProvider: { _ in groupRoot },
            legacyDirectoryOverride: legacyDir
        )
        XCTAssertEqual(try String(contentsOf: migratedStateURL, encoding: .utf8), "LEGACY_STATE")
        XCTAssertTrue(fm.fileExists(atPath: groupRoot.appendingPathComponent("Phonebia/CustomSounds/voice.m4a").path))
        XCTAssertTrue(fm.fileExists(atPath: groupRoot.appendingPathComponent("Phonebia/CustomMedia/meme.gif").path))
        XCTAssertTrue(fm.fileExists(atPath: legacyStateURL.path))

        // 3) Idempotent: never overwrite existing App Group state
        try Data("NEWER_GROUP_STATE".utf8).write(to: migratedStateURL, options: [.atomic])
        AppGroupContainer.migrateLegacyFilesIfNeeded(
            fileManager: fm,
            groupURLProvider: { _ in groupRoot },
            legacyDirectoryOverride: legacyDir
        )
        XCTAssertEqual(try String(contentsOf: migratedStateURL, encoding: .utf8), "NEWER_GROUP_STATE")
    }

    func testProvisioningProfileReaderParsesBinaryWrappedPlistAndFallsBack() {
        let plistXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>CreationDate</key>
            <date>2026-12-14T08:00:00Z</date>
            <key>ExpirationDate</key>
            <date>2026-12-21T08:00:00Z</date>
            <key>TeamName</key>
            <string>Lucas Personal Team</string>
        </dict>
        </plist>
        """
        var rawProfile = Data([0x30, 0x82, 0xFF, 0xFE, 0x80, 0x00])
        rawProfile.append(Data(plistXML.utf8))
        rawProfile.append(Data([0x00, 0xFF, 0xAA, 0xBB]))

        let parsed = ProvisioningProfileReader.parseProfileData(rawProfile)
        XCTAssertNotNil(parsed)
        XCTAssertEqual(parsed?.isFromEmbeddedProfile, true)
        XCTAssertEqual(parsed?.teamName, "Lucas Personal Team")
        XCTAssertEqual(parsed?.expirationDate.timeIntervalSince1970 ?? 0, 1_797_840_000, accuracy: 1.0)

        XCTAssertNil(ProvisioningProfileReader.parseProfileData(Data([0xFF, 0x00, 0xFE])))

        let signedAt = Date(timeIntervalSince1970: 1_797_235_200)
        let fallback = ProvisioningProfileReader.resolveSignatureExpiration(
            fallbackLastSignedAt: signedAt,
            bundle: Bundle(for: Phase0FoundationTests.self)
        )
        XCTAssertFalse(fallback.isFromEmbeddedProfile)
        XCTAssertEqual(
            fallback.expirationDate.timeIntervalSince(signedAt),
            7 * 24 * 3600,
            accuracy: 0.5
        )
    }

    @MainActor
    func testAlarmCoordinatorBackgroundHandlingStopsGraceAndLowLevelBreach() {
        let app = MonitoredApp(name: "Instagram")
        let previewSession = ActiveBreachSession(
            id: UUID(),
            eventID: nil,
            app: app,
            ruleTitle: "Preview",
            warningHeadline: "Test",
            warningBadge: "TEST",
            startedAt: Date(),
            isTestPreview: true,
            graceWindowSeconds: 0.8,
            escalationLevel: 0
        )
        let realGraceSession = ActiveBreachSession(
            id: UUID(),
            eventID: UUID(),
            app: app,
            ruleTitle: "Focus",
            warningHeadline: "Stop",
            warningBadge: "WARN",
            startedAt: Date(),
            isTestPreview: false,
            graceWindowSeconds: 0.8,
            escalationLevel: 3
        )
        let l1AfterGraceSession = ActiveBreachSession(
            id: UUID(),
            eventID: UUID(),
            app: app,
            ruleTitle: "Focus",
            warningHeadline: "Stop",
            warningBadge: "WARN",
            startedAt: Date(),
            isTestPreview: false,
            graceWindowSeconds: 0.8,
            escalationLevel: 1
        )
        let l2AfterGraceSession = ActiveBreachSession(
            id: UUID(),
            eventID: UUID(),
            app: app,
            ruleTitle: "Focus",
            warningHeadline: "Stop",
            warningBadge: "WARN",
            startedAt: Date(),
            isTestPreview: false,
            graceWindowSeconds: 0.8,
            escalationLevel: 2
        )

        XCTAssertEqual(
            AlarmCoordinator.evaluateBackgroundAction(session: nil, graceRemainingSeconds: 0),
            .ignore
        )
        XCTAssertEqual(
            AlarmCoordinator.evaluateBackgroundAction(session: previewSession, graceRemainingSeconds: 0.5),
            .dismissPreview
        )
        XCTAssertEqual(
            AlarmCoordinator.evaluateBackgroundAction(session: realGraceSession, graceRemainingSeconds: 0.5),
            .abortInGraceOrLowLevel
        )
        XCTAssertEqual(
            AlarmCoordinator.evaluateBackgroundAction(session: l1AfterGraceSession, graceRemainingSeconds: 0.0),
            .abortInGraceOrLowLevel
        )
        XCTAssertEqual(
            AlarmCoordinator.evaluateBackgroundAction(session: l2AfterGraceSession, graceRemainingSeconds: 0.0),
            .trackBackgroundLeave(requiredLeaveSeconds: 30.0)
        )

        let coordinator = AlarmCoordinator.shared
        coordinator.triggerTestAlarm(customSettings: AlarmSettings(graceWindowSeconds: 1.5, hapticsEnabled: false))
        XCTAssertNotNil(coordinator.activeBreach)
        coordinator.handleSceneDidEnterBackground()
        XCTAssertNil(coordinator.activeBreach)
        XCTAssertFalse(coordinator.isAlarmSounding)
    }

    @MainActor
    func testEmergencyPassFromActiveBreachEnforces30sMinimumCooldownAndAuditFlag() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_breach_pass_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        var config = store.state.emergencyConfig
        config.cooldownSeconds = 10
        config.escalateCooldownWhenOverQuota = false
        store.updateEmergencyConfig(config)

        let app = store.state.monitoredApps[0]
        XCTAssertEqual(
            RuleEngine.effectiveCooldownSeconds(for: app, in: store.state, fromActiveBreach: false),
            10
        )
        XCTAssertEqual(
            RuleEngine.effectiveCooldownSeconds(for: app, in: store.state, fromActiveBreach: true),
            30
        )

        _ = store.issueEmergencyPass(
            for: app,
            reason: "Urgent family message",
            durationMinutes: 3,
            cooldownWaitedSeconds: 30,
            fromActiveBreach: true
        )
        XCTAssertEqual(store.state.emergencyLogs.first?.fromActiveBreach, true)
        XCTAssertEqual(store.state.emergencyLogs.first?.cooldownWaitedSeconds, 30)
    }

    @MainActor
    func testNotifyAppClosedSettlesActiveTrackedSessionIgnoringNewForegroundAppAndClamps3600s() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_tracked_session_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let instagram = MonitoredApp(name: "Instagram")
        let safari = MonitoredApp(name: "Safari")
        store.addMonitoredApp(instagram)
        store.addMonitoredApp(safari)

        let t0 = Date(timeIntervalSince1970: 1_797_300_000)
        store.startTrackedSession(
            app: instagram,
            intentPurpose: "Reply message",
            grantedMinutes: 5,
            isEmergencyPass: true,
            at: t0
        )
        XCTAssertEqual(store.state.activeTrackedSession?.appID, instagram.id)

        // Simulate iOS passing the newly foregrounded app ("Safari") when Instagram closes 4200s later
        let settledAppID = NotifyAppClosedIntent.handleAppClosed(
            store: store,
            targetAppID: nil,
            appNameOverride: "Safari",
            at: t0.addingTimeInterval(4200)
        )

        XCTAssertEqual(settledAppID, instagram.id)
        XCTAssertNil(store.state.activeTrackedSession)
        XCTAssertEqual(store.state.usageRecords.count, 1)
        XCTAssertEqual(store.state.usageRecords.first?.appID, instagram.id)
        XCTAssertEqual(store.state.usageRecords.first?.appName, "Instagram")
        XCTAssertEqual(store.state.usageRecords.first?.durationSeconds, 3600)
        XCTAssertEqual(RuleEngine.totalTrackedUsageSeconds(in: store.state), 3600)
    }
}
