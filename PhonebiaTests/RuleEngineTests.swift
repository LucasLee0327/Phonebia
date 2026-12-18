import AVFoundation
import XCTest
@testable import Phonebia

final class RuleEngineTests: XCTestCase {
    private var gregorianCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        return cal
    }

    private func makeDate(year: Int, month: Int, day: Int, hour: Int, minute: Int) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = hour
        comps.minute = minute
        comps.second = 0
        return gregorianCalendar.date(from: comps)!
    }

    func testSameDayScheduleWindow() {
        let app = MonitoredApp(name: "Facebook")
        let rule = ScheduleRule(
            title: "Morning Focus",
            startMinute: 9 * 60,
            endMinute: 12 * 60,
            weekdays: Weekday.weekdays,
            appliesToAllApps: true,
            isEnabled: true
        )
        let state = PhonebiaState(monitoredApps: [app], schedules: [rule])

        // Monday 2026-12-07 08:59 -> Allowed
        let before = makeDate(year: 2026, month: 12, day: 7, hour: 8, minute: 59)
        XCTAssertFalse(RuleEngine.evaluate(appID: app.id, in: state, at: before, calendar: gregorianCalendar).isBlocked)

        // Monday 2026-12-07 09:00 -> Blocked
        let inside = makeDate(year: 2026, month: 12, day: 7, hour: 9, minute: 0)
        XCTAssertTrue(RuleEngine.evaluate(appID: app.id, in: state, at: inside, calendar: gregorianCalendar).isBlocked)

        // Monday 2026-12-07 12:00 -> Allowed (half-open [start, end))
        let atEnd = makeDate(year: 2026, month: 12, day: 7, hour: 12, minute: 0)
        XCTAssertFalse(RuleEngine.evaluate(appID: app.id, in: state, at: atEnd, calendar: gregorianCalendar).isBlocked)

        // Saturday 2026-12-05 10:00 -> Allowed (weekdays only)
        let weekend = makeDate(year: 2026, month: 12, day: 5, hour: 10, minute: 0)
        XCTAssertFalse(RuleEngine.evaluate(appID: app.id, in: state, at: weekend, calendar: gregorianCalendar).isBlocked)
    }

    func testCrossMidnightScheduleCarryover() {
        let app = MonitoredApp(name: "Instagram")
        // Friday (weekday 6) 23:30 -> Saturday 07:00
        let rule = ScheduleRule(
            title: "Friday Late Night",
            startMinute: 23 * 60 + 30,
            endMinute: 7 * 60,
            weekdays: [Weekday.friday.rawValue],
            appliesToAllApps: true,
            isEnabled: true
        )
        let state = PhonebiaState(monitoredApps: [app], schedules: [rule])

        // Friday 2026-12-04 23:35 -> Blocked
        let fridayNight = makeDate(year: 2026, month: 12, day: 4, hour: 23, minute: 35)
        XCTAssertTrue(RuleEngine.evaluate(appID: app.id, in: state, at: fridayNight, calendar: gregorianCalendar).isBlocked)

        // Saturday 2026-12-05 03:15 -> Blocked (carried over from Friday)
        let saturdayEarly = makeDate(year: 2026, month: 12, day: 5, hour: 3, minute: 15)
        XCTAssertTrue(RuleEngine.evaluate(appID: app.id, in: state, at: saturdayEarly, calendar: gregorianCalendar).isBlocked)

        // Saturday 2026-12-05 07:05 -> Allowed
        let saturdayMorning = makeDate(year: 2026, month: 12, day: 5, hour: 7, minute: 5)
        XCTAssertFalse(RuleEngine.evaluate(appID: app.id, in: state, at: saturdayMorning, calendar: gregorianCalendar).isBlocked)

        // Sunday 2026-12-06 03:15 -> Allowed (Saturday was not enabled)
        let sundayEarly = makeDate(year: 2026, month: 12, day: 6, hour: 3, minute: 15)
        XCTAssertFalse(RuleEngine.evaluate(appID: app.id, in: state, at: sundayEarly, calendar: gregorianCalendar).isBlocked)
    }

    func testEmergencyPassPriorityAndExpiration() {
        let app = MonitoredApp(name: "Facebook")
        let rule = ScheduleRule(
            title: "All Day Lock",
            startMinute: 0,
            endMinute: 23 * 60 + 59,
            weekdays: Weekday.allDays,
            appliesToAllApps: true,
            isEnabled: true
        )

        let now = makeDate(year: 2026, month: 12, day: 7, hour: 15, minute: 0)
        let quickLock = QuickLockSession(startedAt: now, endsAt: now.addingTimeInterval(3600), appliesToAllApps: true)
        let pass = EmergencyPass(
            appID: app.id,
            appName: app.name,
            reason: "Reply family message",
            issuedAt: now,
            expiresAt: now.addingTimeInterval(300)
        )

        let state = PhonebiaState(
            monitoredApps: [app],
            schedules: [rule],
            activePasses: [pass],
            quickLock: quickLock
        )

        // During pass window: allowed even during schedule & quick lock
        let duringPass = now.addingTimeInterval(120)
        let decisionDuring = RuleEngine.evaluate(appID: app.id, in: state, at: duringPass, calendar: gregorianCalendar)
        XCTAssertFalse(decisionDuring.isBlocked)

        // After 5 min pass expires: immediately blocked again
        let afterPass = now.addingTimeInterval(301)
        let decisionAfter = RuleEngine.evaluate(appID: app.id, in: state, at: afterPass, calendar: gregorianCalendar)
        XCTAssertTrue(decisionAfter.isBlocked)
    }

    func testCooldownEscalationWhenOverQuota() {
        let appStandard = MonitoredApp(name: "Facebook", strictness: .standard)
        let appStrict = MonitoredApp(name: "TikTok", strictness: .strict)
        let now = makeDate(year: 2026, month: 12, day: 7, hour: 23, minute: 45)

        let config = EmergencyConfig(
            cooldownSeconds: 20,
            dailyQuotaEnabled: true,
            dailyFreeQuota: 2,
            escalateCooldownWhenOverQuota: true
        )

        var state = PhonebiaState(monitoredApps: [appStandard, appStrict], emergencyConfig: config)

        XCTAssertEqual(RuleEngine.effectiveCooldownSeconds(for: appStandard, in: state, at: now, calendar: gregorianCalendar), 20)
        XCTAssertEqual(RuleEngine.effectiveCooldownSeconds(for: appStrict, in: state, at: now, calendar: gregorianCalendar), 30)

        // Add 2 emergency logs today (quota reached)
        for idx in 0..<2 {
            state.emergencyLogs.append(
                EmergencyAuditLog(
                    appID: appStandard.id,
                    appName: appStandard.name,
                    reason: "Reason \(idx)",
                    durationMinutes: 5,
                    cooldownWaitedSeconds: 20,
                    frictionMode: .holdButton,
                    wasOverQuota: false,
                    timestamp: now
                )
            )
        }

        let escalated = RuleEngine.effectiveCooldownSeconds(for: appStandard, in: state, at: now, calendar: gregorianCalendar)
        XCTAssertGreaterThan(escalated, 20)
    }

    @MainActor
    func testScheduleLockInPreventsDisablingOrDeleting() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_test_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        guard let firstRule = store.state.schedules.first else {
            XCTFail("Expected seeded schedule")
            return
        }

        let locked = store.lockSchedule(id: firstRule.id, hours: 6)
        XCTAssertTrue(locked)
        XCTAssertFalse(store.toggleSchedule(id: firstRule.id))
        XCTAssertFalse(store.deleteSchedule(id: firstRule.id))
    }

    func testAlarmWaveSynthesizerGeneratesValidNonSilentWAV() {
        let profiles: [AlarmSoundProfile] = [
            .classicAlarm,
            .firmChime,
            .marimbaPulse,
            .retroArcade,
            .voiceReminder,
            .extremeKlaxon,
            .extremeSharpBeep
        ]
        for profile in profiles {
            let wav = AlarmWaveSynthesizer.makeWAVData(for: profile)
            XCTAssertGreaterThan(wav.count, 44, "WAV too small for \(profile)")
            XCTAssertEqual(String(data: wav.subdata(in: 0..<4), encoding: .ascii), "RIFF")
            XCTAssertEqual(String(data: wav.subdata(in: 8..<12), encoding: .ascii), "WAVE")
            XCTAssertEqual(String(data: wav.subdata(in: 12..<16), encoding: .ascii), "fmt ")
            XCTAssertEqual(String(data: wav.subdata(in: 36..<40), encoding: .ascii), "data")

            // Verify non-zero audio energy in PCM payload
            let payload = wav.subdata(in: 44..<wav.count)
            let hasSignal = payload.contains { $0 != 0 }
            XCTAssertTrue(hasSignal, "PCM payload was completely silent for \(profile)")
        }
    }

    func testWarningCopyBankCategoriesAndCustomQuotes() {
        var settings = AlarmSettings(
            enabledQuoteCategories: [.roast, .scientific],
            customQuotes: ["立刻放下手機去寫論文"]
        )

        var seenBadges = Set<String>()
        for _ in 0..<40 {
            let picked = settings.pickWarningCopy()
            XCTAssertFalse(picked.headline.isEmpty)
            seenBadges.insert(picked.badge)
        }
        XCTAssertTrue(seenBadges.contains("ROAST"))
        XCTAssertTrue(seenBadges.contains("RESEARCH"))
        XCTAssertTrue(seenBadges.contains("CUSTOM"))

        // Fallback when all categories and custom quotes are empty
        settings.enabledQuoteCategories = []
        settings.customQuotes = []
        settings.customHeadline = "自訂備援標題"
        XCTAssertEqual(settings.pickWarningCopy().headline, "自訂備援標題")
    }

    @MainActor
    func testSettingsPasscodeAndCustomAudioFallback() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_pin_test_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)

        // Passcode protection lifecycle
        XCTAssertFalse(store.requiresPasscodeForSettings)
        store.enableSettingsPasscode("2580")
        XCTAssertTrue(store.state.settingsLockEnabled)
        XCTAssertFalse(store.requiresPasscodeForSettings)

        store.relockSettings()
        XCTAssertTrue(store.requiresPasscodeForSettings)
        XCTAssertFalse(store.unlockSettings(with: "0000"))
        XCTAssertTrue(store.requiresPasscodeForSettings)
        XCTAssertTrue(store.unlockSettings(with: "2580"))
        XCTAssertFalse(store.requiresPasscodeForSettings)
        XCTAssertTrue(store.disableSettingsPasscode(with: "2580"))
        XCTAssertFalse(store.state.settingsLockEnabled)

        // Custom sound add + delete fallback
        let item = CustomSoundItem(
            name: "別滑了",
            fileName: "nonexistent.m4a",
            source: .recorded,
            durationSeconds: 3.0
        )
        store.addCustomSound(item, selectImmediately: true)
        XCTAssertEqual(store.state.alarmSettings.soundProfile, .customAudio)
        XCTAssertEqual(store.state.alarmSettings.selectedCustomSoundID, item.id)

        store.deleteCustomSound(id: item.id)
        XCTAssertEqual(store.state.alarmSettings.soundProfile, .classicAlarm)
        XCTAssertNil(store.state.alarmSettings.selectedCustomSoundID)

        // Extreme mode relock resets theme & sound safely
        store.unlockExtremeMode()
        var s = store.state.alarmSettings
        s.theme = .redAlert
        s.soundProfile = .extremeKlaxon
        store.updateAlarmSettings(s)
        store.relockExtremeMode()
        XCTAssertFalse(store.state.alarmSettings.extremeModeUnlocked)
        XCTAssertEqual(store.state.alarmSettings.theme, .clinicalAudit)
        XCTAssertEqual(store.state.alarmSettings.soundProfile, .classicAlarm)
    }

    @MainActor
    func testInstantShortPassGrantsShortWindowAndExpiresQuickly() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_instant_test_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        guard let app = store.state.monitoredApps.first else {
            XCTFail("Expected seeded monitored app")
            return
        }

        // Force an always-on Quick Lock so the app is otherwise blocked
        let now = gregorianCalendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 15, minute: 0))!
        store.activateQuickLock(durationMinutes: 60, appliesToAllApps: true, now: now)
        XCTAssertTrue(RuleEngine.evaluate(appID: app.id, in: store.state, at: now, calendar: gregorianCalendar).isBlocked)

        // Issue zero-wait 2-minute Instant Short Pass
        let pass = store.issueInstantShortPass(for: app, now: now)
        XCTAssertEqual(pass.remainingSeconds(at: now), 120)
        XCTAssertEqual(store.state.emergencyLogs.first?.isInstantShortPass, true)
        XCTAssertEqual(store.state.emergencyLogs.first?.cooldownWaitedSeconds, 0)

        // Immediately allowed at +30s
        XCTAssertFalse(RuleEngine.evaluate(appID: app.id, in: store.state, at: now.addingTimeInterval(30), calendar: gregorianCalendar).isBlocked)

        // Automatically blocked again at +121s
        XCTAssertTrue(RuleEngine.evaluate(appID: app.id, in: store.state, at: now.addingTimeInterval(121), calendar: gregorianCalendar).isBlocked)
    }

    func testBackwardCompatibleDecodingOfLegacyV1State() throws {
        let legacyJSON = """
        {
          "schemaVersion": 1,
          "monitoredApps": [
            {
              "id": "11111111-1111-1111-1111-111111111111",
              "name": "Facebook",
              "urlScheme": "fb://",
              "symbolName": "person.2.wave.2.fill",
              "accentHex": "#1877F2",
              "isEnabled": true,
              "strictness": "standard",
              "shortcutConfigured": false,
              "createdAt": "2026-12-05T10:00:00Z"
            }
          ],
          "schedules": [],
          "emergencyConfig": {},
          "activePasses": [],
          "alarmSettings": {
            "theme": "customMedia",
            "soundProfile": "classicAlarm"
          },
          "customSounds": [],
          "customMedia": [],
          "settingsLockEnabled": false,
          "breachHistory": [],
          "emergencyLogs": [],
          "lastSignedAt": "2026-12-05T10:00:00Z",
          "hasCompletedOnboarding": false
        }
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(PhonebiaState.self, from: Data(legacyJSON.utf8))
        XCTAssertEqual(decoded.monitoredApps.count, 1)
        XCTAssertEqual(decoded.blockedWebsites.count, 0)
        XCTAssertFalse(decoded.universalShortcutConfigured)
        XCTAssertTrue(decoded.autoRegisterDetectedApps)
        XCTAssertTrue(decoded.safariAutoTriggerAlarm)
        XCTAssertTrue(decoded.allowAccessDuringCalls)
        XCTAssertFalse(decoded.alarmSettings.customMediaShuffleEnabled)
        XCTAssertEqual(decoded.alarmSettings.theme, .customMedia)
    }

    func testCustomMediaShuffleSelectionAndRepeatAvoidance() {
        let m1 = CustomMediaItem(name: "Img1", fileName: "1.jpg", isGIF: false)
        let m2 = CustomMediaItem(name: "Gif2", fileName: "2.gif", isGIF: true)
        let m3 = CustomMediaItem(name: "Img3", fileName: "3.png", isGIF: false)
        let items = [m1, m2, m3]

        var settings = AlarmSettings(
            theme: .customMedia,
            selectedCustomMediaID: m2.id,
            customMediaShuffleEnabled: false
        )
        XCTAssertEqual(settings.pickCustomMedia(from: items)?.id, m2.id)

        settings.customMediaShuffleEnabled = true
        settings.shuffledCustomMediaIDs = [m1.id, m3.id]
        for _ in 0..<25 {
            let picked = settings.pickCustomMedia(from: items, avoiding: m1.id)
            XCTAssertEqual(picked?.id, m3.id)
        }
    }

    func testBlockedWebsiteNormalizationAndSafariSyncRoundTrip() {
        XCTAssertEqual(BlockedWebsite.normalizeDomain("https://www.YouTube.com/watch?v=123"), "youtube.com")
        XCTAssertEqual(BlockedWebsite.normalizeDomain("m.facebook.com/home"), "m.facebook.com")

        let site = BlockedWebsite(domain: "https://www.threads.net/explore", displayName: "Threads", alwaysBlock: true)
        XCTAssertTrue(site.matches(host: "threads.net"))
        XCTAssertTrue(site.matches(host: "www.threads.net"))
        XCTAssertFalse(site.matches(host: "notthreads.net"))

        let state = PhonebiaState(
            blockedWebsites: [site],
            safariAutoTriggerAlarm: true
        )
        guard let url = SafariSyncBuilder.makeSyncURL(from: state) else {
            XCTFail("Expected sync URL")
            return
        }
        let decoded = SafariSyncBuilder.decodeSyncPayload(from: url)
        XCTAssertEqual(decoded?.websites.first?.domain, "threads.net")
        XCTAssertEqual(decoded?.websites.first?.alwaysBlock, true)
        XCTAssertEqual(decoded?.autoTriggerAlarm, true)
    }

    @MainActor
    func testUniversalShortcutHeartbeatAutoRegistersAndFuzzyMatches() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_heartbeat_test_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let now = Date()

        // Existing preset alias match
        let matched = store.recordShortcutHeartbeat(appName: "ig", autoRegisterIfMissing: true, at: now)
        XCTAssertEqual(matched?.name, "Instagram")
        XCTAssertTrue(store.state.universalShortcutConfigured)
        XCTAssertTrue(store.hasAnyShortcutSetup)

        // New app detected by Get Current App
        let autoAdded = store.recordShortcutHeartbeat(appName: "YouTube", autoRegisterIfMissing: true, at: now)
        XCTAssertEqual(autoAdded?.name, "YouTube")
        XCTAssertEqual(autoAdded?.urlScheme, "youtube://")
        XCTAssertTrue(store.state.monitoredApps.contains { $0.name == "YouTube" })
    }

    func testActiveCallBypassesScheduleAndQuickLockWhenEnabled() {
        let lineApp = MonitoredApp(name: "LINE")
        let messengerApp = MonitoredApp(name: "Messenger")
        let now = makeDate(year: 2026, month: 12, day: 7, hour: 23, minute: 45)
        let rule = ScheduleRule(
            title: "All Day Lock",
            startMinute: 0,
            endMinute: 23 * 60 + 59,
            weekdays: Weekday.allDays,
            appliesToAllApps: true,
            isEnabled: true
        )
        let quickLock = QuickLockSession(
            startedAt: now,
            endsAt: now.addingTimeInterval(3600),
            appliesToAllApps: true
        )
        let state = PhonebiaState(
            monitoredApps: [lineApp, messengerApp],
            schedules: [rule],
            quickLock: quickLock,
            allowAccessDuringCalls: true
        )

        let lineDecision = RuleEngine.evaluate(
            appID: lineApp.id,
            in: state,
            at: now,
            calendar: gregorianCalendar,
            isCallActive: true
        )
        XCTAssertEqual(lineDecision, .allowed(.activeCall))
        XCTAssertFalse(lineDecision.isBlocked)

        let messengerDecision = RuleEngine.evaluate(
            appName: "Messenger",
            in: state,
            at: now,
            calendar: gregorianCalendar,
            isCallActive: true
        )
        XCTAssertEqual(messengerDecision, .allowed(.activeCall))
        XCTAssertFalse(messengerDecision.isBlocked)
    }

    func testActiveCallDoesNotBypassWhenSettingDisabled() {
        let lineApp = MonitoredApp(name: "LINE")
        let now = makeDate(year: 2026, month: 12, day: 7, hour: 10, minute: 0)
        let rule = ScheduleRule(
            title: "Morning Focus",
            startMinute: 9 * 60,
            endMinute: 12 * 60,
            weekdays: Weekday.weekdays,
            appliesToAllApps: true,
            isEnabled: true
        )
        let state = PhonebiaState(
            monitoredApps: [lineApp],
            schedules: [rule],
            allowAccessDuringCalls: false
        )

        let decision = RuleEngine.evaluate(
            appID: lineApp.id,
            in: state,
            at: now,
            calendar: gregorianCalendar,
            isCallActive: true
        )
        XCTAssertTrue(decision.isBlocked)
    }

    func testCallStateMonitorPureDetectionHelpers() {
        let ringing = CallSnapshot(isOutgoing: false, isOnHold: false, hasConnected: false, hasEnded: false)
        let connected = CallSnapshot(isOutgoing: false, isOnHold: false, hasConnected: true, hasEnded: false)
        let onHold = CallSnapshot(isOutgoing: true, isOnHold: true, hasConnected: true, hasEnded: false)
        let ended = CallSnapshot(isOutgoing: false, isOnHold: false, hasConnected: true, hasEnded: true)

        XCTAssertTrue(ringing.isActive)
        XCTAssertTrue(connected.isActive)
        XCTAssertTrue(onHold.isActive)
        XCTAssertFalse(ended.isActive)

        XCTAssertFalse(CallStateMonitor.hasActiveCall(in: []))
        XCTAssertFalse(CallStateMonitor.hasActiveCall(in: [ended]))
        XCTAssertTrue(CallStateMonitor.hasActiveCall(in: [ended, ringing]))

        XCTAssertTrue(CallStateMonitor.isCallAudioOutputPort(.builtInReceiver))
        XCTAssertTrue(CallStateMonitor.isCallAudioOutputPort(.bluetoothHFP))
        XCTAssertFalse(CallStateMonitor.isCallAudioOutputPort(.builtInSpeaker))
        XCTAssertFalse(CallStateMonitor.isCallAudioOutputPort(.bluetoothA2DP))
        XCTAssertFalse(CallStateMonitor.isCallAudioOutputPort(.headphones))

        XCTAssertTrue(CallStateMonitor.isCallAudioRoute(outputs: [.bluetoothHFP]))
        XCTAssertFalse(CallStateMonitor.isCallAudioRoute(outputs: [.builtInSpeaker, .bluetoothA2DP]))
    }

    func testBypassedForCallOutcomeDoesNotInflateBlockedCount() {
        let app = MonitoredApp(name: "LINE")
        let now = makeDate(year: 2026, month: 12, day: 7, hour: 11, minute: 0)
        let state = PhonebiaState(
            monitoredApps: [app],
            breachHistory: [
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: now, ruleTitle: "Focus", outcome: .dismissed),
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: now, ruleTitle: "Focus", outcome: .abortedInGraceWindow),
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: now, ruleTitle: "Focus", outcome: .bypassedForCall),
                BreachEvent(appID: app.id, appName: app.name, triggeredAt: now, ruleTitle: "Focus", outcome: .escalatedToEmergency)
            ]
        )

        XCTAssertEqual(RuleEngine.todayBlockedCount(in: state, at: now, calendar: gregorianCalendar), 2)
    }

    func testEmergencyConfigBackwardCompatibleDecodingIncludesStrictExpiryDefaults() throws {
        let legacyJSON = """
        {
          "cooldownSeconds": 15
        }
        """
        let decoded = try JSONDecoder().decode(EmergencyConfig.self, from: Data(legacyJSON.utf8))
        XCTAssertEqual(decoded.cooldownSeconds, 15)
        XCTAssertTrue(decoded.strictPassExpiryAlarm)
        XCTAssertFalse(decoded.autoRevokePassOnAppClose)
    }

    @MainActor
    func testPassEnforcementExpiryActionMatrix() {
        let now = makeDate(year: 2026, month: 12, day: 7, hour: 10, minute: 0)
        let pass = EmergencyPass(
            appID: UUID(),
            appName: "Instagram",
            reason: "Quick check",
            issuedAt: now,
            expiresAt: now.addingTimeInterval(120)
        )
        let openedAt = now.addingTimeInterval(10)

        // All conditions met -> trigger alarm
        XCTAssertEqual(
            PassEnforcementService.evaluateExpiryAction(
                pass: pass,
                isStillRestrictedAfterExpiry: true,
                strictAlarmEnabled: true,
                hasVerifiedAppCloseAutomation: true,
                allowAccessDuringCalls: true,
                isCallActive: false,
                appOpenedAt: openedAt,
                appClosedAt: nil,
                isPhonebiaInForeground: false
            ),
            .triggerAlarm
        )

        // Closed earlier, then re-opened during the same pass -> trigger alarm
        XCTAssertEqual(
            PassEnforcementService.evaluateExpiryAction(
                pass: pass,
                isStillRestrictedAfterExpiry: true,
                strictAlarmEnabled: true,
                hasVerifiedAppCloseAutomation: true,
                allowAccessDuringCalls: true,
                isCallActive: false,
                appOpenedAt: openedAt,
                appClosedAt: now.addingTimeInterval(5),
                isPhonebiaInForeground: false
            ),
            .triggerAlarm
        )

        // Active call defers alarm
        XCTAssertEqual(
            PassEnforcementService.evaluateExpiryAction(
                pass: pass,
                isStillRestrictedAfterExpiry: true,
                strictAlarmEnabled: true,
                hasVerifiedAppCloseAutomation: true,
                allowAccessDuringCalls: true,
                isCallActive: true,
                appOpenedAt: openedAt,
                appClosedAt: nil,
                isPhonebiaInForeground: false
            ),
            .deferForCall
        )

        // Strict alarm disabled -> skipDisabled
        XCTAssertEqual(
            PassEnforcementService.evaluateExpiryAction(
                pass: pass,
                isStillRestrictedAfterExpiry: true,
                strictAlarmEnabled: false,
                hasVerifiedAppCloseAutomation: true,
                allowAccessDuringCalls: true,
                isCallActive: false,
                appOpenedAt: openedAt,
                appClosedAt: nil,
                isPhonebiaInForeground: false
            ),
            .skipDisabled
        )

        // Missing verified App Closed automation -> skipMissingAppCloseAutomation
        XCTAssertEqual(
            PassEnforcementService.evaluateExpiryAction(
                pass: pass,
                isStillRestrictedAfterExpiry: true,
                strictAlarmEnabled: true,
                hasVerifiedAppCloseAutomation: false,
                allowAccessDuringCalls: true,
                isCallActive: false,
                appOpenedAt: openedAt,
                appClosedAt: nil,
                isPhonebiaInForeground: false
            ),
            .skipMissingAppCloseAutomation
        )

        // Pass issued but target app never opened -> skipAppNotOpened
        XCTAssertEqual(
            PassEnforcementService.evaluateExpiryAction(
                pass: pass,
                isStillRestrictedAfterExpiry: true,
                strictAlarmEnabled: true,
                hasVerifiedAppCloseAutomation: true,
                allowAccessDuringCalls: true,
                isCallActive: false,
                appOpenedAt: nil,
                appClosedAt: nil,
                isPhonebiaInForeground: false
            ),
            .skipAppNotOpened
        )

        // Opened before this pass was issued -> skipAppNotOpened
        XCTAssertEqual(
            PassEnforcementService.evaluateExpiryAction(
                pass: pass,
                isStillRestrictedAfterExpiry: true,
                strictAlarmEnabled: true,
                hasVerifiedAppCloseAutomation: true,
                allowAccessDuringCalls: true,
                isCallActive: false,
                appOpenedAt: now.addingTimeInterval(-15),
                appClosedAt: nil,
                isPhonebiaInForeground: false
            ),
            .skipAppNotOpened
        )

        // User exited blocked app after opening -> skipUserExitedApp
        XCTAssertEqual(
            PassEnforcementService.evaluateExpiryAction(
                pass: pass,
                isStillRestrictedAfterExpiry: true,
                strictAlarmEnabled: true,
                hasVerifiedAppCloseAutomation: true,
                allowAccessDuringCalls: true,
                isCallActive: false,
                appOpenedAt: openedAt,
                appClosedAt: now.addingTimeInterval(45),
                isPhonebiaInForeground: false
            ),
            .skipUserExitedApp
        )

        // Phonebia itself is in foreground -> skipPhonebiaInForeground
        XCTAssertEqual(
            PassEnforcementService.evaluateExpiryAction(
                pass: pass,
                isStillRestrictedAfterExpiry: true,
                strictAlarmEnabled: true,
                hasVerifiedAppCloseAutomation: true,
                allowAccessDuringCalls: true,
                isCallActive: false,
                appOpenedAt: openedAt,
                appClosedAt: nil,
                isPhonebiaInForeground: true
            ),
            .skipPhonebiaInForeground
        )

        // Outside restricted schedule after expiry -> skipNotRestricted
        XCTAssertEqual(
            PassEnforcementService.evaluateExpiryAction(
                pass: pass,
                isStillRestrictedAfterExpiry: false,
                strictAlarmEnabled: true,
                hasVerifiedAppCloseAutomation: true,
                allowAccessDuringCalls: true,
                isCallActive: false,
                appOpenedAt: openedAt,
                appClosedAt: nil,
                isPhonebiaInForeground: false
            ),
            .skipNotRestricted
        )
    }

    @MainActor
    func testPassIssuanceDoesNotArmEnforcementAndAppCloseSignalPersists() throws {
        let legacyJSON = #"{"schemaVersion":3,"monitoredApps":[]}"#
        let decoded = try JSONDecoder().decode(PhonebiaState.self, from: Data(legacyJSON.utf8))
        XCTAssertNil(decoded.lastAppClosedSignalAt)

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_pass_signal_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        PassEnforcementService.shared.disarm(deactivateAudio: false)
        let store = PhonebiaStore(fileURL: tempURL)
        XCTAssertFalse(store.hasVerifiedAppCloseAutomation)

        let app = store.state.monitoredApps[0]
        _ = store.issueEmergencyPass(
            for: app,
            reason: "Check message",
            durationMinutes: 3,
            cooldownWaitedSeconds: 10
        )
        XCTAssertFalse(PassEnforcementService.shared.isArmed)

        let signalDate = makeDate(year: 2026, month: 12, day: 19, hour: 1, minute: 0)
        store.recordAppClosedAutomationSignal(at: signalDate)
        XCTAssertTrue(store.hasVerifiedAppCloseAutomation)
        XCTAssertEqual(store.state.lastAppClosedSignalAt, signalDate)
    }

    func testAlarmWaveSynthesizerKeepAliveWAVIsValidNonZeroPCM() {
        let data = AlarmWaveSynthesizer.makeKeepAliveWAVData()
        XCTAssertGreaterThan(data.count, 44)
        XCTAssertEqual(String(data: data.subdata(in: 0..<4), encoding: .ascii), "RIFF")
        XCTAssertEqual(String(data: data.subdata(in: 8..<12), encoding: .ascii), "WAVE")
        let pcmSlice = data.subdata(in: 44..<data.count)
        XCTAssertTrue(pcmSlice.contains(where: { $0 != 0 }))
    }
}
