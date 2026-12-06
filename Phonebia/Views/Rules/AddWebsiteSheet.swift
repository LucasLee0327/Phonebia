import SwiftUI

public struct AddWebsiteSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared

    @State private var searchText: String = ""
    @State private var customDomain: String = ""
    @State private var customName: String = ""
    @State private var alwaysBlock: Bool = false

    public init() {}

    public var body: some View {
        NavigationStack {
            List {
                if !filteredAddedWebsites.isEmpty {
                    Section {
                        ForEach(filteredAddedWebsites) { site in
                            HStack(spacing: 12) {
                                Button {
                                    HapticAlarmEngine.shared.playHardwareClick()
                                    store.deleteBlockedWebsite(id: site.id)
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(IndustrialTheme.alertCrimson)
                                }
                                .buttonStyle(.plain)

                                Image(systemName: "globe")
                                    .foregroundStyle(IndustrialTheme.signalOrange)
                                    .frame(width: 28, height: 28)
                                    .background(IndustrialTheme.elevatedSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 7))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(site.displayName)
                                        .font(IndustrialTheme.display(15, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.inkPrimary)
                                    Text("\(site.domain) · \(site.alwaysBlock ? "24H 全天候封鎖" : "跟隨禁用排程")")
                                        .font(IndustrialTheme.mono(10))
                                        .foregroundStyle(IndustrialTheme.inkSecondary)
                                }

                                Spacer()

                                Toggle("", isOn: Binding(
                                    get: { site.isEnabled },
                                    set: { _ in
                                        HapticAlarmEngine.shared.playHardwareClick()
                                        store.toggleWebsiteEnabled(id: site.id)
                                    }
                                ))
                                .labelsHidden()
                                .tint(IndustrialTheme.signalOrange)
                            }
                        }
                    } header: {
                        Text("已加入封鎖的網站（\(store.state.blockedWebsites.count)）")
                    }
                }

                Section("手動輸入特定網站網域") {
                    TextField("網域或網址（例如：threads.net / x.com）", text: $customDomain)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                    TextField("顯示名稱（選填，預設為網域）", text: $customName)
                    Toggle("24 小時全天候封鎖（不限排程時段）", isOn: $alwaysBlock)
                        .tint(IndustrialTheme.signalOrange)

                    Button {
                        let normalized = BlockedWebsite.normalizeDomain(customDomain)
                        guard !normalized.isEmpty else { return }
                        HapticAlarmEngine.shared.playSuccessPulse()
                        let site = BlockedWebsite(
                            domain: normalized,
                            displayName: customName.isEmpty ? normalized : customName,
                            category: "自訂網站",
                            isEnabled: true,
                            alwaysBlock: alwaysBlock
                        )
                        store.addBlockedWebsite(site)
                        customDomain = ""
                        customName = ""
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(IndustrialTheme.safeEmerald)
                            Text("加入網站封鎖清單")
                        }
                    }
                    .disabled(BlockedWebsite.normalizeDomain(customDomain).isEmpty)
                }

                if !unaddedPresets.isEmpty {
                    Section {
                        ForEach(unaddedPresets) { preset in
                            Button {
                                HapticAlarmEngine.shared.playSuccessPulse()
                                store.addBlockedWebsite(preset.toBlockedWebsite(alwaysBlock: alwaysBlock))
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(IndustrialTheme.safeEmerald)

                                    Image(systemName: "safari.fill")
                                        .foregroundStyle(IndustrialTheme.silentCyan)
                                        .frame(width: 28, height: 28)
                                        .background(IndustrialTheme.elevatedSurface)
                                        .clipShape(RoundedRectangle(cornerRadius: 7))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(preset.displayName)
                                            .font(IndustrialTheme.display(15, weight: .bold))
                                            .foregroundStyle(IndustrialTheme.inkPrimary)
                                        Text("\(preset.category) · \(preset.domain)")
                                            .font(IndustrialTheme.mono(10))
                                            .foregroundStyle(IndustrialTheme.inkSecondary)
                                    }
                                    Spacer()
                                }
                            }
                        }
                    } header: {
                        Text("一鍵加入常見成癮網站")
                    }
                }
            }
            .searchable(text: $searchText, prompt: "搜尋網站或網域")
            .navigationTitle("選擇封鎖網站")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .font(IndustrialTheme.mono(13, weight: .bold))
                }
            }
        }
    }

    private var normalizedQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private var filteredAddedWebsites: [BlockedWebsite] {
        guard !normalizedQuery.isEmpty else { return store.state.blockedWebsites }
        return store.state.blockedWebsites.filter {
            $0.displayName.lowercased().contains(normalizedQuery)
                || $0.domain.lowercased().contains(normalizedQuery)
        }
    }

    private var unaddedPresets: [BlockedWebsitePreset] {
        BlockedWebsitePreset.catalog.filter { preset in
            let alreadyAdded = store.state.blockedWebsites.contains {
                BlockedWebsite.normalizeDomain($0.domain) == BlockedWebsite.normalizeDomain(preset.domain)
            }
            guard !alreadyAdded else { return false }
            guard !normalizedQuery.isEmpty else { return true }
            return preset.displayName.lowercased().contains(normalizedQuery)
                || preset.domain.lowercased().contains(normalizedQuery)
                || preset.category.lowercased().contains(normalizedQuery)
        }
    }
}
