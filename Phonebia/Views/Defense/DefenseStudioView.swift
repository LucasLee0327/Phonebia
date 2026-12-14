import SwiftUI

public struct DefenseStudioView: View {
    public enum DefenseDrawer: String, CaseIterable, Identifiable {
        case appsAndWeb = "App 與網站"
        case schedules = "排程與規則"
        case directorMedia = "導演音畫庫"
        case costAndRedirect = "代價與導流"

        public var id: String { rawValue }
    }

    @State private var store = PhonebiaStore.shared
    @State private var selectedDrawer: DefenseDrawer = .appsAndWeb
    @State private var showPasscodeSetup: Bool = false
    @State private var newRedirectName: String = ""
    @State private var newRedirectScheme: String = ""

    public init() {}

    public var body: some View {
        NavigationStack {
            Group {
                if store.requiresPasscodeForSettings {
                    SettingsLockedOverlayView(sectionTitle: "DEFENSE STUDIO")
                } else {
                    VStack(spacing: 0) {
                        Picker("工具抽屜", selection: $selectedDrawer) {
                            ForEach(DefenseDrawer.allCases) { drawer in
                                Text(drawer.rawValue).tag(drawer)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(CinemaTheme.celluloidSurface)

                        ScrollView {
                            VStack(spacing: 16) {
                                switch selectedDrawer {
                                case .appsAndWeb:
                                    RulesView(embeddedMode: .appsAndWebsites)
                                case .schedules:
                                    escalationPreviewCard
                                    RulesView(embeddedMode: .schedules)
                                case .directorMedia:
                                    AlarmStudioView(isEmbedded: true)
                                case .costAndRedirect:
                                    costAndRedirectPlaceholderView
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                        }
                    }
                }
            }
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("防線與工具")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showPasscodeSetup = true
                    } label: {
                        Image(systemName: store.state.settingsLockEnabled ? "lock.fill" : "lock.open")
                            .font(.subheadline.bold())
                            .foregroundStyle(store.state.settingsLockEnabled ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                    }
                    .accessibilityLabel("設定密碼保護")
                }
            }
            .sheet(isPresented: $showPasscodeSetup) {
                PasscodeSetupSheet()
            }
        }
    }

    private var escalationPreviewCard: some View {
        let level = store.state.escalationState.currentLevel
        let settings = store.state.alarmSettings
        return CelluloidCard(borderColor: level >= 2 ? CinemaTheme.safelightRed.opacity(0.55) : CinemaTheme.hairline) {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader(
                    "L0-L4",
                    title: "防麻木階梯與社死引爆器",
                    trailing: "CURRENT L\(level)"
                )
                HStack(spacing: 6) {
                    ForEach(0...4, id: \.self) { tier in
                        Text("L\(tier)")
                            .font(CinemaTheme.mono(11, weight: .bold))
                            .foregroundStyle(tier <= level ? CinemaTheme.cinemaObsidian : CinemaTheme.silverHalideSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                tier <= level
                                    ? (tier >= 3 ? CinemaTheme.safelightRed : CinemaTheme.kodakGold)
                                    : CinemaTheme.elevatedReel
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                }

                Toggle("啟用 30m 累加防麻木升級（L0–L4）", isOn: settingsBinding(\.escalationEnabled))
                Toggle("L2+ 啟用 2.0 秒社死倒數引爆條", isOn: settingsBinding(\.detonationCountdownEnabled))
                Toggle("配戴耳機／藍牙自動切最高觸覺模式", isOn: settingsBinding(\.headphoneAutoSilentHaptic))
                Toggle("夜間 Quiet Hours（23:00–07:00）僅震動不響鈴", isOn: Binding(
                    get: { store.state.alarmSettings.quietHours.isEnabled },
                    set: { val in
                        var s = store.state.alarmSettings
                        s.quietHours.isEnabled = val
                        store.updateAlarmSettings(s)
                    }
                ))
                Toggle("啟用 L4 最高警戒鎖定（Opt-in）", isOn: settingsBinding(\.l4OptInEnabled))

                HStack(spacing: 8) {
                    ForEach(1...4, id: \.self) { testLevel in
                        Button("試拉 L\(testLevel)") {
                            HapticAlarmEngine.shared.playHardwareClick()
                            AlarmCoordinator.shared.triggerTestCinemaBreach(level: testLevel)
                        }
                        .font(CinemaTheme.mono(11, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(CinemaTheme.elevatedReel)
                        .foregroundStyle(testLevel >= 3 ? CinemaTheme.safelightRed : CinemaTheme.kodakGold)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
            .font(.caption)
            .tint(CinemaTheme.kodakGold)
        }
    }

    private func settingsBinding(_ keyPath: WritableKeyPath<AlarmSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { store.state.alarmSettings[keyPath: keyPath] },
            set: { val in
                var s = store.state.alarmSettings
                s[keyPath: keyPath] = val
                store.updateAlarmSettings(s)
            }
        )
    }

    private var costAndRedirectPlaceholderView: some View {
        VStack(spacing: 14) {
            FlashcardManagerView()
            learningRedirectTargetsCard
            QRKeyGeneratorView()
        }
    }

    private var learningRedirectTargetsCard: some View {
        CelluloidCard {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader(
                    "REDIRECT",
                    title: "衝動導流學習 App 清單",
                    trailing: "180s 雙倍充能"
                )

                Text("點擊攔截頁「改去讀書」將立刻停止警報並跳轉啟用的學習 App；停留滿 180 秒返回可獲雙倍充能並撕除 L3 NG 封條（每日上限 3 次）。")
                    .font(.caption)
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)

                ForEach(store.state.learningRedirectTargets) { target in
                    HStack {
                        Image(systemName: target.symbolName)
                            .foregroundStyle(CinemaTheme.kodakGold)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(target.name)
                                .font(CinemaTheme.rounded(14, weight: .bold))
                                .foregroundStyle(CinemaTheme.ivoryInk)
                            Text(target.urlScheme)
                                .font(CinemaTheme.mono(10))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { target.isEnabled },
                            set: { enabled in
                                var list = store.state.learningRedirectTargets
                                if let idx = list.firstIndex(where: { $0.id == target.id }) {
                                    list[idx].isEnabled = enabled
                                    store.updateLearningRedirectTargets(list)
                                }
                            }
                        ))
                        .labelsHidden()
                        .tint(CinemaTheme.kodakGold)
                    }
                    .padding(9)
                    .background(CinemaTheme.elevatedReel)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                }

                HStack(spacing: 8) {
                    TextField("名稱（如 Forest）", text: $newRedirectName)
                        .textFieldStyle(.roundedBorder)
                    TextField("Scheme（如 forest://）", text: $newRedirectScheme)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Button("加入") {
                        let cleanName = newRedirectName.trimmingCharacters(in: .whitespacesAndNewlines)
                        let cleanScheme = newRedirectScheme.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanName.isEmpty, cleanScheme.contains("://") else { return }
                        var list = store.state.learningRedirectTargets
                        list.append(LearningRedirectTarget(name: cleanName, urlScheme: cleanScheme, isEnabled: true))
                        store.updateLearningRedirectTargets(list)
                        newRedirectName = ""
                        newRedirectScheme = ""
                        HapticAlarmEngine.shared.playSuccessPulse()
                    }
                    .font(CinemaTheme.mono(11, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(CinemaTheme.kodakGold)
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }
}
