import SwiftUI

public struct ShortcutsWizardView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var coordinator = AlarmCoordinator.shared

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    connectionStatusCard
                    universalStepsCard
                    strictExpiryCard
                    autoSyncOptionsCard
                    safariExtensionCard
                    proTipsCard

                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        store.setUniversalShortcutConfigured(true)
                        store.completeOnboarding()
                        dismiss()
                    } label: {
                        Text("我已完成這 1 條通用捷徑，開始使用 Phonebia")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.safeEmerald, foreground: .black))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(IndustrialTheme.background.ignoresSafeArea())
            .navigationTitle("極簡 1 次性捷徑設定精靈")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("關閉") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("新增自動化") {
                        if let createURL = URL(string: "shortcuts://create-automation") {
                            openURL(createURL)
                        } else if let fallback = URL(string: "shortcuts://") {
                            openURL(fallback)
                        }
                    }
                    .font(IndustrialTheme.mono(12, weight: .bold))
                }
            }
        }
    }

    private var connectionStatusCard: some View {
        let isReady = store.hasAnyShortcutSetup
        return HardwareCard(borderColor: isReady ? IndustrialTheme.safeEmerald.opacity(0.55) : IndustrialTheme.signalOrange.opacity(0.5)) {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeaderTag(
                    "ONE-TIME SETUP",
                    title: isReady ? "通用捷徑已連線" : "全機永遠只需設定 1 條捷徑",
                    trailing: isReady ? "VERIFIED" : "PENDING"
                )
                Text("不用再幫每個 App 重複做設定！只要建立 1 條「通用自動化」，之後你在 Phonebia 裡直接切換開關，就能控制要不要封鎖。")
                    .font(.subheadline)
                    .foregroundStyle(IndustrialTheme.inkSecondary)

                if let lastApp = store.state.lastDetectedAppName {
                    Text("最近一次成功偵測到觸發：\(lastApp)")
                        .font(IndustrialTheme.mono(11, weight: .bold))
                        .foregroundStyle(IndustrialTheme.safeEmerald)
                }
            }
        }
    }

    private var universalStepsCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeaderTag("3 ACTIONS", title: "60 秒建立全機通用攔截自動化")

                wizardRow(
                    step: "01",
                    title: "點右上角「新增自動化」→ 選擇「App」→ 在 App 清單中一次勾選所有想管的 App（如 Facebook、IG、YouTube、Threads…）→ 勾「已開啟」＋「立即執行」→ 下一步。"
                )
                wizardRow(
                    step: "02",
                    title: "點「新增空白自動化」→ 加入動作「取得目前的 App」（iOS 18.2+ 內建）。"
                )
                wizardRow(
                    step: "03",
                    title: "加入「檢查 Phonebia 是否應攔截 App」→ 把「目前開啟的 App 名稱」設為上一步的「目前的 App」（點變數可選名稱）。"
                )
                wizardRow(
                    step: "04",
                    title: "加入「如果 (If)」：條件設為「如果『檢查結果』為 是」→ 在裡面加入「啟動 Phonebia 警報攔截畫面」（參數都可留空），「否則」留空 → 完成！"
                )

                HStack(spacing: 10) {
                    Button {
                        if let createURL = URL(string: "shortcuts://create-automation") {
                            openURL(createURL)
                        } else if let fallback = URL(string: "shortcuts://") {
                            openURL(fallback)
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.up.forward.app.fill")
                            Text("開啟捷徑自動化")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.signalOrange))

                    Button {
                        coordinator.triggerTestAlarm()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "bell.badge.fill")
                            Text("試拉警報")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.elevatedSurface, foreground: IndustrialTheme.signalOrange))
                }
            }
        }
    }

    private var strictExpiryCard: some View {
        HardwareCard(borderColor: IndustrialTheme.cautionAmber.opacity(0.45)) {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeaderTag("STRICT EXPIRY", title: "進階：通行證到期強化控制（選填）")
                Text("Phonebia 內建「背景到期警報守衛」，時間一到會立刻打斷背景影音並拉響警報。若想再升級體驗，可在捷徑自動化加建：")
                    .font(.caption)
                    .foregroundStyle(IndustrialTheme.inkSecondary)

                wizardRow(
                    step: "A",
                    title: "提早離開不誤響：新增自動化「App」（同批受控 App）→ 只勾「已關閉」＋「立即執行」→ 加入「取得目前的 App」與「通知 Phonebia 已離開受控 App」。"
                )
                wizardRow(
                    step: "B",
                    title: "時間到物理強制切出畫面：iOS 建立一個「Phonebia 通行中」專注模式。在「取得 Phonebia 通行證到期時間」有值時設為開啟直到該時間；再建一條「當『Phonebia 通行中』關閉時」→「檢查 Phonebia 是否應攔截 App」→ 若為 是 →「啟動 Phonebia 警報攔截畫面」。"
                )
            }
        }
    }

    private var autoSyncOptionsCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeaderTag("AUTO SYNC", title: "App 選取自動連動")
                Toggle("捷徑觸發時自動將新 App 收錄進受控清單", isOn: Binding(
                    get: { store.state.autoRegisterDetectedApps },
                    set: { store.setAutoRegisterDetectedApps($0) }
                ))
                .font(.subheadline)
                .tint(IndustrialTheme.signalOrange)

                Toggle("我已完成「通用自動化」設定", isOn: Binding(
                    get: { store.state.universalShortcutConfigured },
                    set: { store.setUniversalShortcutConfigured($0) }
                ))
                .font(.subheadline)
                .tint(IndustrialTheme.safeEmerald)
            }
        }
    }

    private var safariExtensionCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeaderTag("SAFARI WEB", title: "特定網站封鎖設定（2 步驟）")
                Text("1. SideStore 安裝或更新 Phonebia 時，若跳出詢問 App Extensions，請選擇「保留（Keep）」才能啟用網站封鎖。\n2. 到 iPhone「設定」→「App」→「Safari」→「延伸功能」開啟「Phonebia 網站防線」並設為允許「所有網站」。\n3. 回到 Phonebia「規則」頁新增想封鎖的網域，按下「同步規則到 Safari」即完成！")
                    .font(.caption)
                    .foregroundStyle(IndustrialTheme.inkSecondary)
            }
        }
    }

    private var proTipsCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeaderTag("PRO TIP", title: "小提醒")
                Text("• 若裝置尚未更新到 iOS 18.2 而找不到「取得目前的 App」，仍可在「檢查 Phonebia 是否應攔截 App」的「指定受控 App」欄位直接選取該 App。\n• 強烈建議把「捷徑」App 本身也勾進同一條自動化並開啟深夜鎖定，防止半夜偷關規則。")
                    .font(.caption)
                    .foregroundStyle(IndustrialTheme.inkSecondary)
            }
        }
    }

    private func wizardRow(step: String, title: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(step)
                .font(IndustrialTheme.mono(12, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(IndustrialTheme.signalOrange)
                .clipShape(RoundedRectangle(cornerRadius: 7))

            Text(title)
                .font(.subheadline)
                .foregroundStyle(IndustrialTheme.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
