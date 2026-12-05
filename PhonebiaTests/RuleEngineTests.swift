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
}
