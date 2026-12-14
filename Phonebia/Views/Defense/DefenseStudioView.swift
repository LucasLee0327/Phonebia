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
        return CelluloidCard(borderColor: level >= 2 ? CinemaTheme.safelightRed.opacity(0.55) : CinemaTheme.hairline) {
            VStack(alignment: .leading, spacing: 10) {
                ReelSectionHeader(
                    "L0-L4",
                    title: "防麻木階梯狀態",
                    trailing: "CURRENT L\(level)"
                )
                HStack(spacing: 6) {
                    ForEach(0...4, id: \.self) { tier in
                        VStack(spacing: 4) {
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
                }
                Text("L0 手滑緩衝 → L1 場記板 → L2 八卦號外與 2.0s 倒數 → L3 膠捲燒熔 → L4 實體鑰匙（Phase 2 完整啟用）。")
                    .font(.caption)
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            }
        }
    }

    private var costAndRedirectPlaceholderView: some View {
        VStack(spacing: 14) {
            CelluloidCard {
                VStack(alignment: .leading, spacing: 10) {
                    ReelSectionHeader("DECKS", title: "多來源閃卡贖回庫", trailing: "PHASE 3")
                    Text("支援匯入 Anki `.apkg` / `.txt`、Quizlet `.tsv`、繁體中文 Big5/UTF-8 `.csv` 與 Obsidian `.md`；觸發 L3 燒熔封條後，答對 3 張到期卡即可顯影。")
                        .font(.caption)
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                }
            }

            CelluloidCard {
                VStack(alignment: .leading, spacing: 10) {
                    ReelSectionHeader("REDIRECT", title: "衝動導流學習 App", trailing: "PHASE 3")
                    Text("在攔截頁可一鍵轉向 Anki、Notion、GoodNotes、Obsidian 等學習 App；停留滿 180 秒返回即可自動撕除 NG 封條並獲得雙倍充能。")
                        .font(.caption)
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                }
            }

            CelluloidCard {
                VStack(alignment: .leading, spacing: 10) {
                    ReelSectionHeader("QR KEY", title: "L4 實體 QR Code 鑰匙", trailing: "OPT-IN")
                    Text("可列印專屬實體鑰匙貼於書桌或遠處牆面，於選配最高警戒級別要求掃碼解鎖（並內建 180 秒冷靜容錯救生索）。")
                        .font(.caption)
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                }
            }
        }
    }
}
