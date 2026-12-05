import SwiftUI

public struct AddAppSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared

    @State private var customName: String = ""
    @State private var customScheme: String = ""
    @State private var strictness: StrictnessLevel = .standard

    public init() {}

    public var body: some View {
        NavigationStack {
            List {
                Section("一鍵加入常見成癮 App") {
                    ForEach(MonitoredAppPreset.catalog) { preset in
                        let alreadyAdded = store.state.monitoredApps.contains {
                            $0.name.lowercased() == preset.name.lowercased()
                        }
                        Button {
                            guard !alreadyAdded else { return }
                            HapticAlarmEngine.shared.playSuccessPulse()
                            store.addMonitoredApp(preset.toMonitoredApp(strictness: strictness))
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: preset.symbolName)
                                    .foregroundStyle(IndustrialTheme.color(fromHex: preset.accentHex))
                                    .frame(width: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(preset.name)
                                        .font(IndustrialTheme.display(15, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.inkPrimary)
                                    Text("\(preset.category) · \(preset.urlScheme)")
                                        .font(IndustrialTheme.mono(10))
                                        .foregroundStyle(IndustrialTheme.inkSecondary)
                                }
                                Spacer()
                                if alreadyAdded {
                                    Text("已加入")
                                        .font(IndustrialTheme.mono(11, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.safeEmerald)
                                } else {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(IndustrialTheme.signalOrange)
                                }
                            }
                        }
                        .disabled(alreadyAdded)
                    }
                }

                Section("自訂其他 App") {
                    TextField("App 名稱（例如：Threads / 傳說對決）", text: $customName)
                    TextField("URL Scheme（選填，例如：threads://）", text: $customScheme)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Picker("嚴格度", selection: $strictness) {
                        ForEach(StrictnessLevel.allCases) { level in
                            Text(level.displayName).tag(level)
                        }
                    }

                    Button("加入自訂 App") {
                        let trimmed = customName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        let app = MonitoredApp(
                            name: trimmed,
                            urlScheme: customScheme.trimmingCharacters(in: .whitespacesAndNewlines),
                            strictness: strictness
                        )
                        store.addMonitoredApp(app)
                        dismiss()
                    }
                    .disabled(customName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle("新增受控 App")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}
