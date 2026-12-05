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
                    introCard
                    stepsCard
                    perAppChecklistCard
                    proTipsCard

                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        store.completeOnboarding()
                        dismiss()
                    } label: {
                        Text("我已完成捷徑綁定，開始使用 Phonebia")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.safeEmerald, foreground: .black))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(IndustrialTheme.background.ignoresSafeArea())
            .navigationTitle("iOS 捷徑自動化設定精靈")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("關閉") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if let url = URL(string: "shortcuts://") {
                        Button("開啟捷徑 App") {
                            openURL(url)
                        }
                        .font(IndustrialTheme.mono(12, weight: .bold))
                    }
                }
            }
        }
    }

    private var introCard: some View {
        HardwareCard(borderColor: IndustrialTheme.signalOrange.opacity(0.45)) {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeaderTag("ARCHITECTURE", title: "為什麼只需設定一次捷徑？")
                Text("免費側載 App 無法使用蘋果付費專屬的 Screen Time 權限。Phonebia 採用與知名軟體「one sec」同級的雙步靜默架構：開放時段與緊急通行時 0 閃爍放行，違規時段瞬間拉響全螢幕警報！")
                    .font(.subheadline)
                    .foregroundStyle(IndustrialTheme.inkSecondary)
            }
        }
    }

    private var stepsCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeaderTag("SETUP", title: "5 步驟完成單一 App 攔截綁定")

                wizardRow(step: "01", title: "打開 iPhone 內建「捷徑」App → 切換至底部「自動化」")
                wizardRow(step: "02", title: "點右上角「+」→ 選擇「App」→ 勾選目標（如 Facebook）與「已開啟」→ 務必選「立即執行」")
                wizardRow(step: "03", title: "新增空白自動化 → 搜尋「Phonebia」→ 加入「檢查 Phonebia 是否應攔截 App」並指定該 App")
                wizardRow(step: "04", title: "加入「如果 (If)」動作：條件設為「如果『檢查結果』為 是」")
                wizardRow(step: "05", title: "在「如果」區塊內加入「啟動 Phonebia 警報攔截畫面」，「否則」保持空白即可！")

                Button {
                    coordinator.triggerTestAlarm()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "bell.badge.fill")
                        Text("立即模擬測試警報畫面與聲音")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.elevatedSurface, foreground: IndustrialTheme.signalOrange))
            }
        }
    }

    private var perAppChecklistCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeaderTag("CHECKLIST", title: "已綁定確認清單")
                ForEach(store.state.monitoredApps) { app in
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        store.markShortcutConfigured(id: app.id, configured: !app.shortcutConfigured)
                    } label: {
                        HStack {
                            Image(systemName: app.shortcutConfigured ? "checkmark.square.fill" : "square")
                                .foregroundStyle(app.shortcutConfigured ? IndustrialTheme.safeEmerald : IndustrialTheme.inkSecondary)
                            Text(app.name)
                                .font(IndustrialTheme.display(15, weight: .bold))
                                .foregroundStyle(IndustrialTheme.inkPrimary)
                            Spacer()
                            Text(app.shortcutConfigured ? "已綁定" : "待設定")
                                .font(IndustrialTheme.mono(11, weight: .bold))
                                .foregroundStyle(app.shortcutConfigured ? IndustrialTheme.safeEmerald : IndustrialTheme.cautionAmber)
                        }
                        .padding(10)
                        .background(IndustrialTheme.elevatedSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var proTipsCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeaderTag("PRO TIP", title: "高階防偷改秘訣")
                Text("1. 把「捷徑」App 本身也加入受控清單並設定深夜封鎖，這樣你就無法在深夜偷關自動化規則。\n2. 在自動化設定裡順便建立一條「每 3 天凌晨 03:00 開啟 SideStore 自動續簽」，免費憑證永遠不會過期！")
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
