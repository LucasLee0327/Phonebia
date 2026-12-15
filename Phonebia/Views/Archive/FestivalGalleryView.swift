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
    @State private var atlas = RemotePosterAtlasService.shared

    @State private var selectedPoster: CinemaPoster?
    @State private var inspectedEntry: PosterArtworkEntry?
    @State private var rarityFilter: AtlasRarityFilter = .all
    @State private var selectedThemeFilter: String = "all"
    @State private var now = Date()

    @State private var isDevelopingAnimation: Bool = false
    @State private var revealProgress: Double = 1.0
    @State private var showNewDiscoveryFlash: Bool = false

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    darkroomHeroSection

                    if Calendar.current.component(.month, from: now) == 12 {
                        EditorialRule()
                        yearInReviewBannerCard
                    }

                    EditorialRule()
                    posterAtlasSection
                    EditorialRule()
                    posterGallerySection
                    EditorialRule()
                    dailyDailiesSection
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
                    isDiscovered: discoveredSet.contains(entry.assetName),
                    themes: atlas.mergedThemes
                )
            }
            .task {
                now = Date()
                store.pruneExpiredSessions(now: now, saveIfChanged: true)
                await atlas.refreshManifestIfNeeded()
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

    // MARK: - 1. Sealed Darkroom Tray -> Developed Tonight Poster

    @ViewBuilder
    private var darkroomHeroSection: some View {
        let todayKey = PosterEngine.dayKey(for: now)
        let todayPoster = store.state.cinemaArchive.posters.first { $0.dayKey == todayKey }
        let isSeized = store.state.isTonightPosterCurrentlySeized(at: now)

        if let todayPoster, !isSeized {
            developedHeroView(todayPoster)
        } else {
            sealedDarkroomTrayView(isSeizedNG: isSeized)
        }
    }

    private func developedHeroView(_ poster: CinemaPoster) -> some View {
        let rarityColor = CinemaTheme.color(fromHex: poster.rarity.accentHex)

        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader(
                "TONIGHT PREMIERE",
                title: "今日已顯影孤本",
                trailing: "\(poster.rarity.editionCode) · \(poster.rarity.displayName)"
            )

            ZStack(alignment: .top) {
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    selectedPoster = poster
                } label: {
                    PosterCanvasView(poster: poster, mode: .detailPreview)
                        .frame(maxWidth: 268)
                        .opacity(revealProgress)
                        .saturation(0.4 + 0.6 * revealProgress)
                        .shadow(color: Color.black.opacity(0.6), radius: 20, y: 10)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)

                if showNewDiscoveryFlash && (poster.isNewDiscovery ?? false) {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                        Text("NEW DISCOVERY · 首次收錄新底片")
                    }
                    .font(CinemaTheme.eyebrow(10, weight: .bold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(CinemaTheme.kodakGold)
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.45), radius: 10)
                    .padding(.top, 12)
                    .transition(.scale.combined(with: .opacity))
                }
            }

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(poster.title)
                        .font(CinemaTheme.editorialSerif(18, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                    Text(poster.drawOriginSummary ?? "抽自【\(poster.resolvedThemeDefinition.displayName)】")
                        .font(CinemaTheme.body(12))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                }

                Spacer()

                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    selectedPoster = poster
                } label: {
                    Text("鑑賞 / 匯出")
                        .font(CinemaTheme.body(13, weight: .semibold))
                        .foregroundStyle(CinemaTheme.cinemaObsidian)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(rarityColor)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize()
            }
        }
    }

    private func sealedDarkroomTrayView(isSeizedNG: Bool) -> some View {
        let perf = PosterEngine.evaluatePerformanceSnapshot(in: store.state, at: now)
        let odds = PosterEngine.rarityOdds(
            equivalentMinutes: perf.equivalentMinutes,
            streakDays: perf.streakDays,
            daysSinceFestivalOrHigher: store.state.cinemaArchive.daysSinceFestivalOrHigher,
            daysSincePalmeOr: store.state.cinemaArchive.daysSincePalmeOr,
            redeemedComebackToday: perf.redeemedComebackToday
        )

        return VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader(
                isSeizedNG ? "DARKROOM LOCKED" : "DARKROOM TRAY · SEALED",
                title: isSeizedNG ? "暗房因 L3 破戒扣押中" : "今晚暗房待顯影",
                trailing: "\(perf.equivalentMinutes)m 等價曝光"
            )

            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [
                                CinemaTheme.safelightRed.opacity(isDevelopingAnimation ? 0.42 : 0.18),
                                CinemaTheme.celluloidSurface,
                                CinemaTheme.cinemaObsidian
                            ],
                            center: .top,
                            startRadius: 10,
                            endRadius: 340
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(
                                (isSeizedNG ? CinemaTheme.safelightRed : CinemaTheme.kodakGold).opacity(0.42),
                                lineWidth: 0.9
                            )
                    )

                VStack(spacing: 14) {
                    SprocketRailView()

                    Spacer(minLength: 6)

                    ZStack {
                        Circle()
                            .strokeBorder(
                                (isSeizedNG ? CinemaTheme.safelightRed : CinemaTheme.kodakGold).opacity(0.45),
                                lineWidth: 1.2
                            )
                            .frame(width: 68, height: 68)
                        Image(systemName: isSeizedNG ? "lock.fill" : (isDevelopingAnimation ? "sparkles" : "film"))
                            .font(.system(size: 26))
                            .foregroundStyle(isSeizedNG ? CinemaTheme.safelightRed : CinemaTheme.kodakGold)
                    }

                    VStack(spacing: 5) {
                        Text(isSeizedNG ? "NG 待補拍狀態" : (isDevelopingAnimation ? "正在暗房顯影今晚孤本..." : "今日底片尚未開箱"))
                            .font(CinemaTheme.editorialSerif(20, weight: .bold))
                            .foregroundStyle(CinemaTheme.ivoryInk)

                        if isSeizedNG {
                            Text("完成一次 L3 閃卡／承諾句／180 秒學習導流贖回後，即可解鎖暗房並獲得逆轉抽獎加成。")
                                .font(CinemaTheme.body(12))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 12)
                        } else {
                            let bonusM = perf.doubleBonusCountToday * 15
                            let deflectM = min(15, perf.blockedCount * 3)
                            Text("片場 \(perf.focusMinutes)m ＋ 導流 +\(bonusM)m ＋ 擊退 +\(deflectM)m ＝ \(perf.equivalentMinutes)m")
                                .font(CinemaTheme.body(12))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                    }

                    // Live 4-tier probability chips
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(odds.bracketName)
                                .font(CinemaTheme.eyebrow(9, weight: .bold))
                                .foregroundStyle(CinemaTheme.kodakGold)
                            Spacer()
                            if odds.pityTriggered {
                                Text("保底必出 ED. III+")
                                    .font(CinemaTheme.eyebrow(9, weight: .bold))
                                    .foregroundStyle(CinemaTheme.patinaGreen)
                            }
                        }

                        HStack(spacing: 6) {
                            oddsChip(rarity: .standard, pct: odds.percentage(for: .standard))
                            oddsChip(rarity: .silverPrint, pct: odds.percentage(for: .silverPrint))
                            oddsChip(rarity: .festivalSelect, pct: odds.percentage(for: .festivalSelect))
                            oddsChip(rarity: .palmeOr, pct: odds.percentage(for: .palmeOr))
                        }
                    }
                    .padding(12)
                    .background(Color.black.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(CinemaTheme.hairline, lineWidth: 0.6))

                    Spacer(minLength: 4)

                    SprocketRailView()
                }
                .padding(14)
            }
            .frame(maxWidth: 300)
            .frame(maxWidth: .infinity)

            Button {
                developInDarkroom()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: isSeizedNG ? "lock.slash" : "camera.aperture")
                    Text(isSeizedNG ? "請先完成 L3 贖回再顯影" : (isDevelopingAnimation ? "暗房顯影中..." : "進入暗房，顯影今晚驚喜海報"))
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(CinemaActionButtonStyle(
                fill: isSeizedNG ? CinemaTheme.celluloidSurface : CinemaTheme.kodakGold,
                foreground: isSeizedNG ? CinemaTheme.silverHalideSecondary : CinemaTheme.cinemaObsidian
            ))
            .disabled(isSeizedNG || isDevelopingAnimation)
        }
    }

    private func oddsChip(rarity: PosterRarity, pct: Double) -> some View {
        let color = CinemaTheme.color(fromHex: rarity.accentHex)
        return VStack(spacing: 2) {
            Text(rarity.editionCode)
                .font(CinemaTheme.eyebrow(8, weight: .bold))
                .foregroundStyle(color)
            Text(String(format: "%.0f%%", pct))
                .font(CinemaTheme.numeric(11, weight: .bold))
                .foregroundStyle(CinemaTheme.ivoryInk)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(CinemaTheme.celluloidSurface.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private func developInDarkroom() {
        guard !isDevelopingAnimation else { return }
        HapticAlarmEngine.shared.playHardwareClick()
        isDevelopingAnimation = true

        Task {
            await atlas.refreshManifestIfNeeded()
            let poster = store.developTonightPoster(at: now)
            if let assetName = poster.artworkAssetName,
               let entry = atlas.mergedCatalogEntries.first(where: { $0.assetName == assetName }) {
                _ = await atlas.ensureImageDownloaded(for: entry)
            }
            try? await Task.sleep(nanoseconds: 450_000_000)

            await MainActor.run {
                revealProgress = 0.05
                isDevelopingAnimation = false
                withAnimation(.easeOut(duration: 1.15)) {
                    revealProgress = 1.0
                }
                if poster.rarity.tierRank >= 3 {
                    HapticAlarmEngine.shared.playClapperboardDoubleTap()
                } else {
                    HapticAlarmEngine.shared.playSuccessPulse()
                }
                if poster.isNewDiscovery == true {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.72)) {
                        showNewDiscoveryFlash = true
                    }
                }
            }
        }
    }

    // MARK: - 2. Year in Review Banner (December only)

    private var yearInReviewBannerCard: some View {
        let summary = BehaviorAnalyticsEngine.buildYearInReview(in: store.state, at: now)
        let totalCatalog = atlas.mergedCatalogEntries.count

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
                    Text("\(summary.directorTitle) · 已收集 \(discoveredSet.count)/\(totalCatalog) 款底圖")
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

    // MARK: - 3. Collectible Remote + Bundled Poster Atlas

    private var posterAtlasSection: some View {
        let allEntries = atlas.mergedCatalogEntries
        let themes = atlas.mergedThemes
        let unlockedCount = allEntries.filter { discoveredSet.contains($0.assetName) }.count
        let filteredEntries = allEntries.filter { entry in
            let rarityMatch = rarityFilter.rarity.map { entry.minRarity == $0 } ?? true
            let themeMatch = (selectedThemeFilter == "all") || (entry.themeID == selectedThemeFilter)
            return rarityMatch && themeMatch
        }
        let progress = allEntries.isEmpty ? 0.0 : Double(unlockedCount) / Double(allEntries.count)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                EditorialSectionHeader(
                    "POSTER ATLAS",
                    title: "暗房膠捲圖鑑",
                    trailing: "\(unlockedCount) / \(allEntries.count)"
                )
            }

            HStack(spacing: 8) {
                Text(atlas.remoteManifest != nil
                     ? "雲端圖庫已連線（v\(atlas.remoteManifest?.version ?? "1") · \(allEntries.count) 款）"
                     : "離線內建底片庫（\(allEntries.count) 款）")
                    .font(CinemaTheme.body(11))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                Spacer()
                Button {
                    HapticAlarmEngine.shared.playHardwareClick()
                    Task { await atlas.refreshManifestIfNeeded(force: true) }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: atlas.isSyncing ? "arrow.triangle.2.circlepath.circle.fill" : "arrow.clockwise")
                        Text(atlas.isSyncing ? "同步中" : "檢查新海報")
                    }
                    .font(CinemaTheme.body(11, weight: .semibold))
                    .foregroundStyle(CinemaTheme.kodakGold)
                }
                .buttonStyle(.plain)
            }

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

            // 5-Theme Filter Strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    themeFilterPill(id: "all", title: "全部主題")
                    ForEach(themes) { theme in
                        themeFilterPill(id: theme.id, title: theme.displayName)
                    }
                }
            }

            // Rarity Filter Strip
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
                                if isUnlocked, let uiImg = atlas.loadUIImage(for: entry.assetName) {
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

    private func themeFilterPill(id: String, title: String) -> some View {
        let selected = selectedThemeFilter == id
        return Button {
            HapticAlarmEngine.shared.playHardwareClick()
            selectedThemeFilter = id
        } label: {
            Text(title)
                .font(CinemaTheme.body(12, weight: selected ? .semibold : .regular))
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(selected ? CinemaTheme.elevatedReel : CinemaTheme.celluloidSurface)
                .foregroundStyle(selected ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .strokeBorder(selected ? CinemaTheme.kodakGold.opacity(0.5) : CinemaTheme.hairline, lineWidth: 0.6)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 4. Developed Historical Posters

    private var posterGallerySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            EditorialSectionHeader(
                "FESTIVAL ARCHIVE",
                title: "已沖洗孤本海報牆",
                trailing: "共 \(store.state.cinemaArchive.posters.count) 張"
            )

            if store.state.cinemaArchive.posters.isEmpty {
                Text("尚未沖洗任何電影海報。點擊上方「進入暗房，顯影今晚驚喜海報」抽出第一張典藏孤本。")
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
                                    Text("\(poster.rarity.displayName) · \(poster.resolvedThemeDefinition.displayName)")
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
}

private struct PosterArtworkInspectSheet: View {
    @Environment(\.dismiss) private var dismiss
    let entry: PosterArtworkEntry
    let isDiscovered: Bool
    let themes: [PosterThemeDefinition]

    private var rarityColor: Color {
        CinemaTheme.color(fromHex: entry.minRarity.accentHex)
    }

    private var themeName: String {
        PosterThemeDefinition.resolved(forThemeID: entry.themeID, in: themes).displayName
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if isDiscovered, let img = RemotePosterAtlasService.shared.loadUIImage(for: entry.assetName) {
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
                                Text("尚未收錄底片 #\(String(format: "%02d", entry.catalogNumber))")
                                    .font(CinemaTheme.editorialSerif(18, weight: .bold))
                                    .foregroundStyle(CinemaTheme.ivoryInk)
                                Text("在暗房顯影抽中此主題池與對應稀有度時，將自動解鎖收入圖鑑。")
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

                        Text("主題池：\(themeName) · Season \(entry.season)")
                            .font(CinemaTheme.body(13))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)

                        Text("收錄方式：\(entry.conditionHint)")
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
