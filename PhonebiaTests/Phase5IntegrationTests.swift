import Foundation
import XCTest
@testable import Phonebia

final class Phase5IntegrationTests: XCTestCase {
    func testWidgetSharedSnapshotRoundTripAndActiveFilmingDetection() throws {
        let now = Date(timeIntervalSince1970: 1_765_700_000)
        var hours = Array(repeating: 0, count: 24)
        hours[9] = 25
        hours[14] = 45

        let original = WidgetSharedSnapshot(
            updatedAt: now,
            todayFocusMinutes: 70,
            todayFocusSessions: 2,
            todayBlockedCount: 3,
            todaySoberPercent: 98,
            enabledAppCount: 2,
            hasShortcutSetup: true,
            activeFilmingTitle: "讀內科",
            activeFilmingStart: now,
            activeFilmingEnd: now.addingTimeInterval(1500),
            hourlyFocusMinutes: hours
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(WidgetSharedSnapshot.self, from: data)
        XCTAssertEqual(decoded, original)
        XCTAssertTrue(decoded.isFilmingActive(at: now.addingTimeInterval(300)))
        XCTAssertFalse(decoded.isFilmingActive(at: now.addingTimeInterval(1600)))
    }

    func testPendingControlCommandWriteConsumeAndExpiry() {
        let suiteName = "phonebia.test.command.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let now = Date()
        let fresh = PendingControlCommand(action: "startFilming", durationMinutes: 25, createdAt: now.addingTimeInterval(-10))
        PendingControlCommand.write(fresh, defaults: defaults)

        let consumed = PendingControlCommand.consumeIfFresh(now: now, maxAgeSeconds: 120, defaults: defaults)
        XCTAssertEqual(consumed?.durationMinutes, 25)
        XCTAssertNil(PendingControlCommand.consumeIfFresh(now: now, maxAgeSeconds: 120, defaults: defaults))

        let stale = PendingControlCommand(action: "startFilming", durationMinutes: 45, createdAt: now.addingTimeInterval(-300))
        PendingControlCommand.write(stale, defaults: defaults)
        XCTAssertNil(PendingControlCommand.consumeIfFresh(now: now, maxAgeSeconds: 120, defaults: defaults))
    }

    @MainActor
    func testShortcutHealthStatusNoFalseAlarmsAndThreeDayReminder() throws {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("phonebia_health_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = PhonebiaStore(fileURL: tempURL)
        let now = Date()

        // 1) Unconfigured brand-new setup
        store.setUniversalShortcutConfigured(false)
        for app in store.state.monitoredApps {
            var copy = app
            copy.shortcutConfigured = false
            copy.lastInterceptedAt = nil
            store.updateMonitoredApp(copy)
        }
        XCTAssertEqual(store.shortcutHealthStatus(now: now), .unconfigured)

        // 2) Manual setup without heartbeat baseline yet -> healthy (no false alarm)
        store.setUniversalShortcutConfigured(true)
        XCTAssertEqual(store.shortcutHealthStatus(now: now), .healthy)

        // 3) Stale heartbeat (>72h) WITH enabled monitored app -> triggers stale check
        _ = store.recordShortcutHeartbeat(appName: "Instagram", at: now.addingTimeInterval(-4 * 86_400))
        XCTAssertEqual(
            store.shortcutHealthStatus(now: now),
            .staleNeedsCheck(daysSinceLastHeartbeat: 4)
        )

        // 4) Disabling all monitored apps -> healthy (paused user gets zero false alarm)
        for app in store.state.monitoredApps where app.isEnabled {
            store.toggleAppEnabled(id: app.id)
        }
        XCTAssertEqual(store.shortcutHealthStatus(now: now), .healthy)

        // Re-enable and receive fresh heartbeat -> healthy again
        if let first = store.state.monitoredApps.first {
            store.toggleAppEnabled(id: first.id)
        }
        _ = store.recordShortcutHeartbeat(appName: "Instagram", at: now.addingTimeInterval(-3600))
        XCTAssertEqual(store.shortcutHealthStatus(now: now), .healthy)

        // Legacy PhonebiaState without lastShortcutHeartbeatAt decodes cleanly
        let legacyJSON = #"{"schemaVersion":2,"monitoredApps":[]}"#
        let decoded = try JSONDecoder().decode(PhonebiaState.self, from: Data(legacyJSON.utf8))
        XCTAssertNil(decoded.lastShortcutHeartbeatAt)
    }

    @MainActor
    func testAlarmKitSchedulerSafeFallbackAndCancelIdempotency() async {
        let now = Date()
        let session = FocusTimerSession(
            title: "Phase 5 測試",
            startedAt: now,
            targetEndAt: now.addingTimeInterval(600),
            durationMinutes: 10
        )
        let backend = await AlarmKitScheduler.shared.scheduleFilmingCompletion(session: session)
        XCTAssertEqual(backend, .localNotificationFallback)
        AlarmKitScheduler.shared.cancelFilmingCompletion()
        AlarmKitScheduler.shared.cancelFilmingCompletion()
    }

    @MainActor
    func testDeepLinkActionStartsFilmingSessionAndSelectsStudioTab() {
        let store = PhonebiaStore.shared
        let originalActive = store.state.activeFocusSession
        let originalQL = store.state.quickLock
        defer {
            store.state.activeFocusSession = originalActive
            store.state.quickLock = originalQL
        }
        store.state.activeFocusSession = nil
        store.state.quickLock = nil

        let router = AppRouter.shared
        router.selectedTab = .archive
        router.handleDeepLink(URL(string: "phonebia://action?minutes=30")!)

        XCTAssertEqual(router.selectedTab, .studio)
        XCTAssertEqual(store.state.activeFocusSession?.durationMinutes, 30)
    }
}
