import Foundation
import UserNotifications

@MainActor
public final class NotificationService {
    public static let shared = NotificationService()

    private init() {}

    public func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    public func authorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    public func scheduleEmergencyPassExpiryNotifications(for pass: EmergencyPass, strictMode: Bool = false) {
        let center = UNUserNotificationCenter.current()
        let ids = passNotificationIDs(for: pass.appID)
        center.removePendingNotificationRequests(withIdentifiers: ids)

        let totalSeconds = pass.expiresAt.timeIntervalSinceNow
        if totalSeconds > 75 {
            let warnContent = UNMutableNotificationContent()
            warnContent.title = "緊急通行證即將到期"
            warnContent.body = "\(pass.appName) 剩餘 1 分鐘通行時間，請準備收尾關閉。"
            warnContent.sound = .default
            warnContent.interruptionLevel = strictMode ? .timeSensitive : .active

            let warnTrigger = UNTimeIntervalNotificationTrigger(
                timeInterval: totalSeconds - 60,
                repeats: false
            )
            center.add(UNNotificationRequest(
                identifier: "phonebia.pass.warn.\(pass.appID.uuidString)",
                content: warnContent,
                trigger: warnTrigger
            ))
        }

        if totalSeconds > 5 {
            if strictMode {
                let offsets: [TimeInterval] = [0, 12, 28]
                for (index, offset) in offsets.enumerated() {
                    let expireContent = UNMutableNotificationContent()
                    expireContent.title = index == 0 ? "通行時間已結束" : "⚠️ \(pass.appName) 已超時！"
                    expireContent.body = index == 0
                        ? "\(pass.appName) 已恢復封鎖警戒。請立刻離開該 App。"
                        : "\(pass.appName) 通行證已過期 \(Int(offset)) 秒，請立刻退出並返回 Phonebia。"
                    expireContent.sound = .default
                    expireContent.interruptionLevel = .timeSensitive

                    let expireTrigger = UNTimeIntervalNotificationTrigger(
                        timeInterval: totalSeconds + offset,
                        repeats: false
                    )
                    center.add(UNNotificationRequest(
                        identifier: "phonebia.pass.expire.\(index).\(pass.appID.uuidString)",
                        content: expireContent,
                        trigger: expireTrigger
                    ))
                }
            } else {
                let expireContent = UNMutableNotificationContent()
                expireContent.title = "通行證已到期"
                expireContent.body = "\(pass.appName) 已自動恢復封鎖警戒。"
                expireContent.sound = .default
                expireContent.interruptionLevel = .active

                let expireTrigger = UNTimeIntervalNotificationTrigger(
                    timeInterval: totalSeconds,
                    repeats: false
                )
                center.add(UNNotificationRequest(
                    identifier: "phonebia.pass.expire.0.\(pass.appID.uuidString)",
                    content: expireContent,
                    trigger: expireTrigger
                ))
            }
        }
    }

    public func cancelEmergencyPassNotifications(for appID: UUID) {
        let center = UNUserNotificationCenter.current()
        let ids = passNotificationIDs(for: appID)
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    public func schedulePassExpiryAlarmActiveNotification(appName: String) {
        let center = UNUserNotificationCenter.current()
        let id = "phonebia.pass.alarm.active"
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = "⏰ 通行時間已到・警報啟動"
        content.body = "\(appName) 已超時！請立刻離開並點此回到 Phonebia 關閉警報。"
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.5, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    public func cancelPassExpiryAlarmActiveNotifications() {
        let center = UNUserNotificationCenter.current()
        let id = "phonebia.pass.alarm.active"
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.removeDeliveredNotifications(withIdentifiers: [id])
    }

    private func passNotificationIDs(for appID: UUID) -> [String] {
        let key = appID.uuidString
        return [
            "phonebia.pass.warn.\(key)",
            "phonebia.pass.expire.\(key)",
            "phonebia.pass.expire.0.\(key)",
            "phonebia.pass.expire.1.\(key)",
            "phonebia.pass.expire.2.\(key)"
        ]
    }

    public func scheduleBackgroundEscapeReminder(appName: String) {
        let content = UNMutableNotificationContent()
        content.title = "警報尚未解除"
        content.body = "偵測到離開 Phonebia，\(appName) 仍處於禁止時段，請回畫面確認關閉。"
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1.5, repeats: false)
        let req = UNNotificationRequest(
            identifier: "phonebia.escape.reminder",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(req)
    }

    public func scheduleSideStoreResignReminder(from signedAt: Date) {
        scheduleSideStoreResignReminder(expirationDate: signedAt.addingTimeInterval(7 * 24 * 3600))
    }

    public func scheduleSideStoreResignReminder(expirationDate: Date) {
        let center = UNUserNotificationCenter.current()
        let id = "phonebia.sidestore.resign"
        center.removePendingNotificationRequests(withIdentifiers: [id])

        // Remind 24h before provisioning profile expiration (Day 6 for 7-day certs)
        let fireDate = expirationDate.addingTimeInterval(-24 * 3600)
        guard fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "SideStore 簽章剩餘不到 24 小時"
        content.body = "請開啟 SideStore 進行續簽，避免 Phonebia 防線過期失效。"
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    public func scheduleNightlyDarkroomReminder(
        enabled: Bool,
        hasActivityToday: Bool,
        alreadyDevelopedToday: Bool,
        now: Date = Date(),
        calendar: Calendar = .current
    ) {
        let center = UNUserNotificationCenter.current()
        let id = "phonebia.darkroom.nightly"
        center.removePendingNotificationRequests(withIdentifiers: [id])

        guard enabled, hasActivityToday, !alreadyDevelopedToday else { return }

        var comps = calendar.dateComponents([.year, .month, .day], from: now)
        comps.hour = 21
        comps.minute = 30
        guard let fireDate = calendar.date(from: comps), fireDate > now else { return }

        let content = UNMutableNotificationContent()
        content.title = "今晚暗房底片已就緒 🎞️"
        content.body = "今天辛苦守住專注了，進「私人影展」顯影今晚的專屬驚喜海報吧。"
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    public func cancelNightlyDarkroomReminder() {
        let center = UNUserNotificationCenter.current()
        let id = "phonebia.darkroom.nightly"
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.removeDeliveredNotifications(withIdentifiers: [id])
    }
}
