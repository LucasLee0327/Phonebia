import SwiftUI

public struct CinemaSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var atlas = RemotePosterAtlasService.shared
    @State private var showPasscodeSetup = false
    @State private var showClearConfirm = false
    @State private var birthYearSelection: Int = 2002

    public init() {}

    public var body: some View {
        let info = store.signatureExpirationInfo()
        let daysLeft = ProvisioningProfileReader.daysRemaining(until: info.expirationDate)

        NavigationStack {
            Form {
                Section("SideStore 側載簽章狀態") {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("剩餘 \(daysLeft) 天（\(info.expirationDate.formatted(date: .abbreviated, time: .shortened))）")
                                .font(CinemaTheme.body(15, weight: .semibold))
                                .foregroundStyle(daysLeft <= 2 ? CinemaTheme.safelightRed : CinemaTheme.kodakGold)
                            Text(info.isFromEmbeddedProfile ? "已自動解析內嵌簽章描述檔" : "模擬器或無描述檔（採 7 天預設估算）")
                                .font(.caption)
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        Spacer()
                        if !info.isFromEmbeddedProfile {
                            Button("我剛續簽") {
                                HapticAlarmEngine.shared.playSuccessPulse()
                                store.markResignedNow()
                                NotificationService.shared.scheduleSideStoreResignReminder(
                                    expirationDate: store.signatureExpirationInfo().expirationDate
                                )
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }

                Section("暗房海報與遠端圖庫") {
                    Toggle("晚間 21:30 提醒進暗房顯影今日海報", isOn: Binding(
                        get: { store.state.alarmSettings.nightlyDarkroomReminderEnabled },
                        set: { val in
                            var s = store.state.alarmSettings
                            s.nightlyDarkroomReminderEnabled = val
                            store.updateAlarmSettings(s)
                            if !val {
                                NotificationService.shared.cancelNightlyDarkroomReminder()
                            }
                        }
                    ))
                    .tint(CinemaTheme.kodakGold)

                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("遠端底片庫（Phonebia-posters）")
                                .font(CinemaTheme.body(14, weight: .medium))
                            Text(atlas.remoteManifest != nil
                                 ? "已連線 v\(atlas.remoteManifest?.version ?? "1") · 共 \(atlas.mergedCatalogEntries.count) 款"
                                 : "目前使用內建離線圖庫（\(atlas.mergedCatalogEntries.count) 款）")
                                .font(.caption)
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        Spacer()
                        Button(atlas.isSyncing ? "同步中" : "立即同步") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            Task { await atlas.refreshManifestIfNeeded(force: true) }
                        }
                        .disabled(atlas.isSyncing)
                        .foregroundStyle(CinemaTheme.kodakGold)
                    }
                }

                Section("人生 4000 週膠捲設定") {
                    Picker("出生年份", selection: $birthYearSelection) {
                        ForEach(1955...2018, id: \.self) { year in
                            Text("\(String(year)) 年").tag(year)
                        }
                    }
                    Button("儲存出生年份") {
                        store.updateUserBirthYear(birthYearSelection)
                        HapticAlarmEngine.shared.playSuccessPulse()
                    }
                }

                Section("系統整合與安全") {
                    Button {
                        dismiss()
                        router.presentOnboardingWizard = true
                    } label: {
                        Label("iOS 捷徑自動化設定與狀態檢查", systemImage: "bolt.shield")
                    }

                    Button {
                        showPasscodeSetup = true
                    } label: {
                        Label(
                            store.state.settingsLockEnabled ? "管理設定保護密碼（已啟用）" : "設定防手滑保護密碼（PIN）",
                            systemImage: store.state.settingsLockEnabled ? "lock.fill" : "lock.open"
                        )
                    }
                }

                Section("資料管理") {
                    Button("清除所有歷史紀錄與帳本", role: .destructive) {
                        showClearConfirm = true
                    }
                }
            }
            .navigationTitle("片場設定與系統資訊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
            .onAppear {
                if let saved = store.state.cinemaProfile.userBirthYear {
                    birthYearSelection = saved
                }
            }
            .sheet(isPresented: $showPasscodeSetup) {
                PasscodeSetupSheet()
            }
            .confirmationDialog("確定清除所有歷史攔截、開拍紀錄與帳本？", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清除紀錄", role: .destructive) {
                    store.clearAnalyticsHistory()
                }
                Button("取消", role: .cancel) {}
            }
        }
    }
}
