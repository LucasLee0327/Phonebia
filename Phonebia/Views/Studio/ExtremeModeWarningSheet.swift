import SwiftUI

public struct ExtremeModeWarningSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared

    @State private var ackStartleRisk: Bool = false
    @State private var ackNoTraumaHistory: Bool = false

    public var onUnlocked: (() -> Void)?

    public init(onUnlocked: (() -> Void)? = nil) {
        self.onUnlocked = onUnlocked
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HardwareCard(borderColor: IndustrialTheme.alertCrimson) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                Image(systemName: "exclamationmark.octagon.fill")
                                    .font(.title)
                                    .foregroundStyle(IndustrialTheme.alertCrimson)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("EXTREME MODULE · 高壓警戒確認")
                                        .font(IndustrialTheme.mono(11, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.alertCrimson)
                                    Text("極端警報模式解鎖前風險告知")
                                        .font(IndustrialTheme.display(18, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.inkPrimary)
                                }
                            }

                            Text("此模組包含高對比「核廠紅黑警示畫面（Red Alert）」以及「雙音警笛／尖銳高頻蜂鳴」音效。\n\n如果你曾經對國家級警報、防空警報或突然巨響產生心悸、恐慌或創傷反應，強烈建議不要開啟此模式；一般的「自我審問畫面 + 經典鬧鐘／自訂錄音」已經足夠有效。")
                                .font(.subheadline)
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                        }
                    }

                    HardwareCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeaderTag("CONFIRM", title: "請逐項確認以下事項才能解鎖")

                            Toggle(isOn: $ackStartleRisk) {
                                Text("我了解此模式會使用高壓紅黑視覺與較尖銳的警報頻率，可能造成驚嚇或生理緊張。")
                                    .font(.subheadline)
                            }
                            .tint(IndustrialTheme.alertCrimson)

                            Divider().overlay(IndustrialTheme.hairline)

                            Toggle(isOn: $ackNoTraumaHistory) {
                                Text("我確認目前身心狀況適合使用高強度警示，且不會在安靜／開車等危險場合誤用。")
                                    .font(.subheadline)
                            }
                            .tint(IndustrialTheme.alertCrimson)
                        }
                    }

                    Button {
                        HapticAlarmEngine.shared.playWarningBump()
                        store.unlockExtremeMode()
                        onUnlocked?()
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "lock.open.trianglebadge.exclamationmark.fill")
                            Text("我已確認風險，解鎖極端警報模組")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.alertCrimson))
                    .disabled(!(ackStartleRisk && ackNoTraumaHistory))

                    Button("保持安全預設，取消返回") {
                        dismiss()
                    }
                    .font(IndustrialTheme.mono(12, weight: .semibold))
                    .foregroundStyle(IndustrialTheme.inkSecondary)
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .background(IndustrialTheme.background.ignoresSafeArea())
            .navigationTitle("極端模式安全鎖")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
    }
}
