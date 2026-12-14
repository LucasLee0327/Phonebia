import SwiftUI
import UIKit

public struct FestivalGalleryView: View {
    private enum AtlasRarityFilter: String, CaseIterable, Identifiable {
        case all = "全部"
        case standard = "35mm 典藏"
        case silverPrint = "銀鹽手洗"
        case festivalSelect = "影展競賽"
        case palmeOr = "金棕櫚特映"

        var id: String { rawValue }

        var rarity: PosterRarity? {
            switch self {
            case .all: return nil
            case .standard: return .standard
            case .silverPrint: return .silverPrint
            case .festivalSelect: return .festivalSelect
            case .palmeOr: return .palmeOr
            }
        }
    }

    @State private var store = PhonebiaStore.shared
    @State private var router = AppRouter.shared
    @State private var selectedPoster: CinemaPoster?
    @State private var inspectedEntry: PosterArtworkEntry?
    @State private var rarityFilter: AtlasRarityFilter = .all
    @State private var now = Date()

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    featuredTonightHero
                    EditorialRule()
                    yearInReviewBannerCard
                    EditorialRule()
                    posterAtlasSection
                    EditorialRule()
                    posterGallerySection
                    EditorialRule()
                    dailyDailiesSection
                    EditorialRule()
                    unlockedStylesSection
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            .cinemaScrollEdgeSafe()
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("私人影展")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        router.presentYearInReview = true
                    } label: {
                        Image(systemName: "sparkles.tv")
                            .symbolRenderingMode(.monochrome)
                            .foregroundStyle(CinemaTheme.kodakGold)
                    }
                    .accessibilityLabel("年度影展回顧")
                }
            }
            .sheet(item: $selectedPoster) { poster in
                PosterDetailView(poster: poster)
            }
            .sheet(item: $inspectedEntry) { entry in
                PosterArtworkInspectSheet(
                    entry: entry,
                    isDiscovered: discoveredSet.contains(entry.assetName)
                )
            }
            .onAppear {
                now = Date()
                _ = store.refreshUnlockedPosterStyles(at: now)
            }
        }
    }

    private var discoveredSet: Set<String> {
        let fromPosters = Set(
            store.state.cinemaArchive.posters
                .filter { !$0.isSeizedNG }
                .compactMap(\.artworkAssetName)
        )
        return store.state.cinemaArchive.discoveredArtworks.union(fromPosters)
    }

    // MARK: - 1. Tonight's Featured Poster

    private var featuredTonightHero: some View {
        let todayKey = PosterEngine.dayKey(for: now)
        let previewPoster = store.state.cinemaArchive.posters.first { $0.dayKey == todayKey }
            ?? store.state.cinemaArchive.posters.first
            ?? PosterEngine.generateNightlyPoster(in: store.state, at: now)
        let focusMinutes = RuleEngine.todayFocusMinutes(in: store.state, at: now)

        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader(
                "TONIGHT FEATURE",
                title: "今日映演海報",
                trailing: "\(previewPoster.rarity.editionCode) · \(previewPoster.rarity.displayName)"
            )

            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                let developed = store.developTonightPoster(at: now)
                selectedPoster = developed
            } label: {
                PosterCanvasView(poster: previewPoster, mode: .detailPreview)
                    .frame(maxWidth: 268)
                    .shadow(color: Color.black.opacity(0.6), radius: 20, y: 10)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(previewPoster.title)
                        .font(CinemaTheme.editorialSerif(18, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                    Text(
                        store.state.isTonightPosterSeizedNG
                        ? "因 L3 破戒蓋上 NG 封條，完成贖回後永久顯影。"
                        : "今日累積 \(focusMinutes) 分鐘深度片場時間"
                    )
                    .font(CinemaTheme.body(12))
                    .foregroundStyle(store.state.isTonightPosterSeizedNG ? CinemaTheme.safelightRed : CinemaTheme.silverHalideSecondary)
                }

                Spacer()

                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    let poster = store.developTonightPoster(at: now)
                    selectedPoster = poster
                } label: {
                    Text("顯影 / 切換")
                        .font(CinemaTheme.body(13, weight: .semibold))
                        .foregroundStyle(CinemaTheme.cinemaObsidian)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(CinemaTheme.kodakGold)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize()
            }
        }
    }

    // MARK: - 2. Year in Review Banner

    private var yearInReviewBannerCard: some View {
        let summary = BehaviorAnalyticsEngine.buildYearInReview(in: store.state, at: now)

        return Button {
            HapticAlarmEngine.shared.playHardwareClick()
            router.presentYearInReview = true
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ANNUAL RETROSPECTIVE · \(String(summary.year))")
                        .font(CinemaTheme.eyebrow(9, weight: .bold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                        .tracking(1.4)
                    Text("開啟年度影展回顧 & IG 分享卡")
                        .font(CinemaTheme.editorialSerif(17, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                    Text("\(summary.directorTitle) · 已收集 \(discoveredSet.count)/\(PosterArtworkCatalog.allEntries.count) 款底圖")
                        .font(CinemaTheme.body(11))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                }
                Spacer()
                Image(systemName: "arrow.up.right.circle.fill")
                    .font(.title2)
                    .foregroundStyle(CinemaTheme.kodakGold)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CinemaTheme.celluloidSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(CinemaTheme.kodakGold.opacity(0.38), lineWidth: 0.7)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 3. Collectible Nano Banana Poster Atlas

    private var posterAtlasSection: some View {
        let allEntries = PosterArtworkCatalog.allEntries
        let unlockedCount = allEntries.filter { discoveredSet.contains($0.assetName) }.count
        let filteredEntries = allEntries.filter { entry in
            guard let targetRarity = rarityFilter.rarity else { return true }
            return entry.minRarity == targetRarity
        }
        let progress = allEntries.isEmpty ? 0.0 : Double(unlockedCount) / Double(allEntries.count)

        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader(
                "POSTER ATLAS",
                title: "Nano Banana 膠捲海報圖鑑",
                trailing: "\(unlockedCount) / \(allEntries.count)"
            )

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(CinemaTheme.celluloidSurface)
                        .frame(height: 5)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(CinemaTheme.kodakGold)
                        .frame(width: max(6, geo.size.width * progress), height: 5)
                }
            }
            .frame(height: 5)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(AtlasRarityFilter.allCases) { filter in
                        let selected = rarityFilter == filter
                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            rarityFilter = filter
                        } label: {
                            Text(filter.rawValue)
                                .font(CinemaTheme.body(12, weight: selected ? .semibold : .regular))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(selected ? CinemaTheme.kodakGold : CinemaTheme.celluloidSurface)
                                .foregroundStyle(selected ? CinemaTheme.cinemaObsidian : CinemaTheme.silverHalideSecondary)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule().strokeBorder(CinemaTheme.hairline, lineWidth: selected ? 0 : 0.6)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 12
            ) {
                ForEach(filteredEntries) { entry in
                    let isUnlocked = discoveredSet.contains(entry.assetName)
                    let rarityColor = CinemaTheme.color(fromHex: entry.minRarity.accentHex)

                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        inspectedEntry = entry
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            ZStack(alignment: .topLeading) {
                                if isUnlocked, let uiImg = UIImage(named: entry.assetName) {
                                    Image(uiImage: uiImg)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(maxWidth: .infinity)
                                        .aspectRatio(9.0 / 16.0, contentMode: .fill)
                                        .clipped()
                                } else {
                                    ZStack {
                                        LinearGradient(
                                            colors: [CinemaTheme.celluloidSurface, CinemaTheme.cinemaObsidian],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                        VStack(spacing: 6) {
                                            Image(systemName: "lock.fill")
                                                .font(.caption)
                                                .foregroundStyle(rarityColor.opacity(0.75))
                                            Text(entry.minRarity.editionCode)
                                                .font(CinemaTheme.eyebrow(9, weight: .bold))
                                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                                        }
                                    }
                                    .aspectRatio(9.0 / 16.0, contentMode: .fit)
                                }

                                Text(String(format: "#%02d", entry.catalogNumber))
                                    .font(CinemaTheme.eyebrow(8, weight: .bold))
                                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(isUnlocked ? rarityColor : CinemaTheme.silverHalideSecondary.opacity(0.65))
                                    .clipShape(RoundedRectangle(cornerRadius: 3))
                                    .padding(6)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(
                                        isUnlocked ? rarityColor.opacity(0.45) : CinemaTheme.hairline,
                                        lineWidth: 0.7
                                    )
                            )

                            Text(isUnlocked ? entry.moodTitle : entry.conditionHint)
                                .font(CinemaTheme.body(11, weight: isUnlocked ? .semibold : .regular))
                                .foregroundStyle(isUnlocked ? CinemaTheme.ivoryInk : CinemaTheme.silverHalideSecondary)
                                .lineLimit(1)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 4. Developed Historical Posters

    private var posterGallerySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader(
                "FESTIVAL ARCHIVE",
                title: "已沖洗日誌海報牆",
                trailing: "共 \(store.state.cinemaArchive.posters.count) 張"
            )

            if store.state.cinemaArchive.posters.isEmpty {
                Text("尚未沖洗任何電影海報。點擊上方「顯影 / 切換」開啟第一張典藏作品。")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(store.state.cinemaArchive.posters) { poster in
                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                selectedPoster = poster
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    PosterCanvasView(poster: poster, mode: .galleryThumbnail)
                                        .frame(width: 136)
                                    Text(poster.title)
                                        .font(CinemaTheme.editorialSerif(13, weight: .bold))
                                        .foregroundStyle(CinemaTheme.ivoryInk)
                                        .lineLimit(1)
                                        .frame(width: 136, alignment: .leading)
                                    Text("\(poster.rarity.displayName) · \(poster.genreStyle.displayName)")
                                        .font(CinemaTheme.body(11))
                                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                                        .lineLimit(1)
                                        .frame(width: 136, alignment: .leading)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    // MARK: - 5. Midday Dailies Card

    private var dailyDailiesSection: some View {
        let todayKey = PosterEngine.dayKey(for: now)
        let todayDailies = store.state.cinemaArchive.dailiesCards.first { $0.dayKey == todayKey }
        let canClaim = PosterEngine.canClaimDailies(in: store.state, at: now)

        return VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader("DAILIES", title: "午間場記板毛片卡", trailing: todayKey)

            if let todayDailies {
                DailiesCardView(card: todayDailies)
            } else if canClaim {
                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    _ = store.claimTodayDailiesCard(at: now)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "clapperboard")
                        Text("領取今日「場記板毛片卡」")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle())
            } else {
                Text("12:00 後且今日完成 1 場開拍或擊退 1 次誘惑，即可在暗房領取午間場記板毛片卡。")
                    .font(CinemaTheme.body(13))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    .lineSpacing(3)
            }
        }
    }

    // MARK: - 6. Genre Collection Cabinet

    private var unlockedStylesSection: some View {
        let unlocked = PosterEngine.evaluateUnlockedStyles(in: store.state, at: now)
        return VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader(
                "GENRES",
                title: "暗房流派典藏櫃",
                trailing: "\(unlocked.count) / \(PosterGenreStyle.allCases.count)"
            )

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(PosterGenreStyle.allCases) { style in
                    let isUnlocked = unlocked.contains(style)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(CinemaTheme.color(fromHex: style.accentHex))
                                .frame(width: 8, height: 8)
                            Text(style.displayName)
                                .font(CinemaTheme.body(13, weight: .semibold))
                                .foregroundStyle(isUnlocked ? CinemaTheme.ivoryInk : CinemaTheme.silverHalideSecondary)
                                .lineLimit(1)
                            Spacer()
                            Image(systemName: isUnlocked ? "checkmark.circle.fill" : "lock")
                                .font(.caption2)
                                .foregroundStyle(isUnlocked ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                        }
                        Text(style.unlockRequirement)
                            .font(CinemaTheme.body(11))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            .lineLimit(2)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
                    .background(CinemaTheme.celluloidSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(isUnlocked ? CinemaTheme.kodakGold.opacity(0.32) : CinemaTheme.hairline, lineWidth: 0.6)
                    )
                }
            }
        }
    }
}

private struct PosterArtworkInspectSheet: View {
    @Environment(\.dismiss) private var dismiss
    let entry: PosterArtworkEntry
    let isDiscovered: Bool

    private var rarityColor: Color {
        CinemaTheme.color(fromHex: entry.minRarity.accentHex)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if isDiscovered, let img = UIImage(named: entry.assetName) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 300)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(rarityColor.opacity(0.45), lineWidth: 0.8)
                            )
                            .frame(maxWidth: .infinity)
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(CinemaTheme.celluloidSurface)
                            VStack(spacing: 12) {
                                Image(systemName: "lock.fill")
                                    .font(.largeTitle)
                                    .foregroundStyle(rarityColor)
                                Text("尚未顯影底片 #\(String(format: "%02d", entry.catalogNumber))")
                                    .font(CinemaTheme.editorialSerif(18, weight: .bold))
                                    .foregroundStyle(CinemaTheme.ivoryInk)
                                Text("達成下方掉落條件後，當晚顯影海報即有機會收入圖鑑。")
                                    .font(CinemaTheme.body(12))
                                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 24)
                            }
                        }
                        .frame(maxWidth: 260)
                        .aspectRatio(9.0 / 16.0, contentMode: .fit)
                        .frame(maxWidth: .infinity)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Text(entry.minRarity.editionCode)
                                .font(CinemaTheme.eyebrow(10, weight: .bold))
                                .foregroundStyle(CinemaTheme.cinemaObsidian)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(rarityColor)
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                            Text(entry.minRarity.displayName)
                                .font(CinemaTheme.body(14, weight: .semibold))
                                .foregroundStyle(rarityColor)
                            Spacer()
                            Text(isDiscovered ? "已收錄" : "未解鎖")
                                .font(CinemaTheme.eyebrow(10, weight: .bold))
                                .foregroundStyle(isDiscovered ? CinemaTheme.patinaGreen : CinemaTheme.silverHalideSecondary)
                        }

                        Text(isDiscovered ? entry.moodTitle : "神秘暗房典藏底圖")
                            .font(CinemaTheme.editorialSerif(22, weight: .bold))
                            .foregroundStyle(CinemaTheme.ivoryInk)

                        Text("掉落條件：\(entry.conditionHint)")
                            .font(CinemaTheme.body(13))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    }
                }
                .padding(20)
            }
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("圖鑑 #\(String(format: "%02d", entry.catalogNumber))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
    }
}
