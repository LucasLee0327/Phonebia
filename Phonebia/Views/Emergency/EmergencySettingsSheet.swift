import SwiftUI

public struct EmergencySettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var config: EmergencyConfig

    public init() {
        _config = State(initialValue: PhonebiaStore.shared.state.emergencyConfig)
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("冷靜等待時間（全程無聲）") {
                    Picker("基礎冷靜秒數", selection: $config.cooldownSeconds) {
                        Text("15 秒").tag(15)
                        Text("25 秒（建議）").tag(25)
                        Text("45 秒").tag(45)
                        Text("60 秒").tag(60)
                    }
                }

                Section("驗證阻力選項") {
                    Picker("摩擦模式", selection: $config.frictionMode) {
                        ForEach(EmergencyFrictionMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    Text(config.frictionMode.summary)
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)

                    if config.frictionMode.requiresHold {
                        Stepper("長按確認秒數：\(config.holdDurationSeconds) 秒", value: $config.holdDurationSeconds, in: 3...20)
                    }

                    if config.frictionMode.requiresPhrase {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("自訂承諾句")
                                .font(.caption)
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                            TextField("承諾句", text: $config.commitmentPhrase)
                        }
                    }
                }

                Section("誠實配額與懲罰") {
                    Toggle("啟用每日免費額度限制", isOn: $config.dailyQuotaEnabled)
                    if config.dailyQuotaEnabled {
                        Stepper("每日免費次數：\(config.dailyFreeQuota) 次", value: $config.dailyFreeQuota, in: 1...5)
                        Toggle("超額時自動倍增冷靜時間", isOn: $config.escalateCooldownWhenOverQuota)
                    }
                }
            }
            .navigationTitle("緊急通道防作弊設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        store.updateEmergencyConfig(config)
                        dismiss()
                    }
                }
            }
        }
    }
}
