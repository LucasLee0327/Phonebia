import SwiftUI
import UIKit

public struct YearInReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var currentSlide: Int = 0
    @State private var now = Date()

    public init() {}

    private var summary: YearInReviewSummary {
        BehaviorAnalyticsEngine.buildYearInReview(in: store.state, at: now)
    }

    public var body: some View {
        ZStack {
            CinemaTheme.cinemaObsidian.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ANNUAL RETROSPECTIVE · \(String(summary.year))")
                            .font(CinemaTheme.eyebrow(10, weight: .bold))
                            .foregroundStyle(CinemaTheme.kodakGold)
                            .tracking(1.6)
                        Text("年度人生影展回顧")
                            .font(CinemaTheme.body(15, weight: .semibold))
                            .foregroundStyle(CinemaTheme.ivoryInk)
                    }

                    Spacer()

                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.bold())
                            .foregroundStyle(CinemaTheme.ivoryInk)
                            .frame(width: 32, height: 32)
                            .background(CinemaTheme.celluloidSurface)
                            .clipShape(Circle())
                            .overlay(Circle().strokeBorder(CinemaTheme.hairline, lineWidth: 0.6))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("關閉年度回顧")
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)

                EditorialRule()

                TabView(selection: $currentSlide) {
                    openingSlide.tag(0)
                    impulseBattleSlide.tag(1)
                    learningDividendSlide.tag(2)
                    festivalCollectionSlide.tag(3)
                    shareCardSlide.tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            now = Date()
        }
    }

    // MARK: - Slides

    private var openingSlide: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            Text("REEL 01 · 導演年度定剪")
                .font(CinemaTheme.eyebrow(11, weight: .bold))
                .foregroundStyle(CinemaTheme.kodakGold)
                .tracking(1.8)

            Text(String(summary.year))
                .font(CinemaTheme.heroDisplay(96, weight: .light))
                .foregroundStyle(CinemaTheme.ivoryInk)

            Text(summary.directorTitle)
                .font(CinemaTheme.editorialSerif(28, weight: .bold))
                .foregroundStyle(CinemaTheme.kodakGold)
                .lineSpacing(4)

            EditorialRule()

            HStack(spacing: 24) {
                statBlock(
                    label: "累計有效片場時間",
                    value: "\(summary.totalFocusMinutes)m",
                    sub: String(format: "約 %.1f 小時", Double(summary.totalFocusMinutes) / 60.0)
                )
                statBlock(
                    label: "年度殺青鏡頭",
                    value: "\(summary.totalFocusSessions) 場",
                    sub: "35mm 真實底片曝光"
                )
            }

            Spacer()
            slideNextHint(label: "左右滑動查看下一幕", targetSlide: 1)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 44)
    }

    private var impulseBattleSlide: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            Text("REEL 02 · 大拇指對決")
                .font(CinemaTheme.eyebrow(11, weight: .bold))
                .foregroundStyle(CinemaTheme.safelightRed)
                .tracking(1.8)

            Text("\(summary.totalBlockedImpulses)")
                .font(CinemaTheme.heroDisplay(92, weight: .light))
                .foregroundStyle(CinemaTheme.ivoryInk)

            Text("次把滑手機的衝動\n硬生生拉回片場")
                .font(CinemaTheme.editorialSerif(26, weight: .bold))
                .foregroundStyle(CinemaTheme.ivoryInk)
                .lineSpacing(5)

            EditorialRule()

            HStack(spacing: 24) {
                statBlock(
                    label: "自我煞車成功佔比",
                    value: "\(summary.selfBrakePercent)%",
                    sub: "未轉急事通道比例"
                )
                statBlock(
                    label: "年度頭號誘惑宿敵",
                    value: summary.topNemesisAppName,
                    sub: summary.topNemesisBreaches > 0 ? "交手 \(summary.topNemesisBreaches) 次" : "零破戒紀錄"
                )
            }

            Spacer()
            slideNextHint(label: "繼續觀看衝動轉化紅利", targetSlide: 2)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 44)
    }

    private var learningDividendSlide: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            Text("REEL 03 · 衝動煉金術")
                .font(CinemaTheme.eyebrow(11, weight: .bold))
                .foregroundStyle(CinemaTheme.patinaGreen)
                .tracking(1.8)

            Text("轉手滑為產出")
                .font(CinemaTheme.editorialSerif(30, weight: .bold))
                .foregroundStyle(CinemaTheme.ivoryInk)

            Text("每一次想打開社群時選擇「改去讀書」或答完閃卡，都把多巴胺碎片變成了長留大腦的知識。")
                .font(CinemaTheme.body(14))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                .lineSpacing(4)

            EditorialRule()

            HStack(spacing: 20) {
                statBlock(
                    label: "導流學習 App",
                    value: "\(summary.studyRedirectCount) 次",
                    sub: "替代行為成功"
                )
                statBlock(
                    label: "閃卡累計複習",
                    value: "\(summary.flashcardReviews) 張",
                    sub: "SM-2 記憶強化"
                )
                statBlock(
                    label: "最長守戒連勝",
                    value: "\(summary.bestStreakDays) 天",
                    sub: "無超額通行"
                )
            }

            Spacer()
            slideNextHint(label: "檢視年度暗房館藏", targetSlide: 3)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 44)
    }

    private var festivalCollectionSlide: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()
            Text("REEL 04 · 暗房膠捲典藏")
                .font(CinemaTheme.eyebrow(11, weight: .bold))
                .foregroundStyle(CinemaTheme.kodakGold)
                .tracking(1.8)

            HStack(alignment: .center, spacing: 16) {
                if let signature = summary.signaturePoster {
                    PosterCanvasView(poster: signature, mode: .galleryThumbnail)
                        .frame(width: 124)
                        .shadow(color: .black.opacity(0.6), radius: 14, y: 6)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(summary.highestRarity.displayName)
                        .font(CinemaTheme.editorialSerif(24, weight: .bold))
                        .foregroundStyle(CinemaTheme.color(fromHex: summary.highestRarity.accentHex))
                    Text("今年獲得最高規格印製等級")
                        .font(CinemaTheme.body(12))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)

                    EditorialRule()

                    Text("海報圖鑑已收錄 \(summary.discoveredArtworkCount) / \(summary.totalArtworkCount) 款")
                        .font(CinemaTheme.numeric(14, weight: .semibold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                    Text("共沖洗 \(summary.totalPostersDeveloped) 張日誌海報")
                        .font(CinemaTheme.body(12))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                }
            }

            Spacer()
            slideNextHint(label: "前往領取 IG 限動 9:16 分享卡", targetSlide: 4)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 44)
    }

    private var shareCardSlide: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("IG STORY · 9:16 年度影展紀念海報")
                    .font(CinemaTheme.eyebrow(10, weight: .bold))
                    .foregroundStyle(CinemaTheme.kodakGold)
                    .tracking(1.5)

                YearInReviewShareCardView(summary: summary, mode: .detailPreview)
                    .frame(maxWidth: 278)
                    .shadow(color: .black.opacity(0.65), radius: 22, y: 10)

                if let rendered = renderIGStoryImage() {
                    ShareLink(
                        item: Image(uiImage: rendered),
                        preview: SharePreview("Phonebia \(summary.year) 年度影展回顧", image: Image(uiImage: rendered))
                    ) {
                        Label("儲存 1080×1920 分享卡 / 分享至 IG 限動", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CinemaActionButtonStyle())
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 10)
            .padding(.bottom, 46)
        }
    }

    private func statBlock(label: String, value: String, sub: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(CinemaTheme.body(11))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
            Text(value)
                .font(CinemaTheme.numeric(22, weight: .bold))
                .foregroundStyle(CinemaTheme.ivoryInk)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(sub)
                .font(CinemaTheme.body(11))
                .foregroundStyle(CinemaTheme.kodakGold)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func slideNextHint(label: String, targetSlide: Int) -> some View {
        Button {
            HapticAlarmEngine.shared.playHardwareClick()
            withAnimation(.easeInOut(duration: 0.25)) {
                currentSlide = targetSlide
            }
        } label: {
            HStack {
                Text(label)
                    .font(CinemaTheme.body(13, weight: .medium))
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.caption)
            }
            .foregroundStyle(CinemaTheme.kodakGold)
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }

    @MainActor
    private func renderIGStoryImage() -> UIImage? {
        let renderer = ImageRenderer(
            content: YearInReviewShareCardView(summary: summary, mode: .fullBleedExport)
                .frame(width: 360, height: 640)
        )
        renderer.scale = 3.0
        return renderer.uiImage
    }
}

public struct YearInReviewShareCardView: View {
    public let summary: YearInReviewSummary
    public var mode: PosterRenderMode

    public init(summary: YearInReviewSummary, mode: PosterRenderMode = .detailPreview) {
        self.summary = summary
        self.mode = mode
    }

    private var backdropAssetName: String {
        if let signature = summary.signaturePoster?.artworkAssetName,
           RemotePosterAtlasService.shared.loadUIImage(for: signature) != nil {
            return signature
        }
        return "poster_art_palme_gold"
    }

    public var body: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            let scale = w / 320.0
            let corner: CGFloat = mode == .fullBleedExport ? 0 : 12

            ZStack {
                LinearGradient(
                    colors: [CinemaTheme.cinemaObsidian, Color(red: 0.09, green: 0.07, blue: 0.05)],
                    startPoint: .top,
                    endPoint: .bottom
                )

                if let img = RemotePosterAtlasService.shared.loadUIImage(for: backdropAssetName) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .opacity(0.76)
                        .colorEffect(
                            ShaderLibrary.filmGrain(
                                .float2(Float(geo.size.width), Float(geo.size.height)),
                                .float(17.0),
                                .float(0.032)
                            )
                        )
                }

                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [Color.black.opacity(0.84), Color.black.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 185 * scale)
                    Spacer()
                    LinearGradient(
                        colors: [Color.black.opacity(0.0), Color.black.opacity(0.78), Color.black.opacity(0.95)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 330 * scale)
                }

                VStack(alignment: .leading, spacing: 10 * scale) {
                    HStack {
                        Text("PHONEBIA FESTIVAL · \(String(summary.year))")
                            .font(CinemaTheme.eyebrow(8 * scale, weight: .bold))
                            .foregroundStyle(CinemaTheme.kodakGold)
                            .tracking(1.4)
                        Spacer()
                        Text("\(summary.discoveredArtworkCount)/\(summary.totalArtworkCount) REELS")
                            .font(CinemaTheme.eyebrow(8 * scale, weight: .semibold))
                            .foregroundStyle(CinemaTheme.ivoryInk.opacity(0.8))
                    }

                    Text("ANNUAL\nRETROSPECTIVE")
                        .font(CinemaTheme.heroDisplay(28 * scale, weight: .light))
                        .foregroundStyle(CinemaTheme.ivoryInk.opacity(0.92))
                        .lineSpacing(-2 * scale)

                    Spacer()

                    Text(summary.highestRarity.englishBadge)
                        .font(CinemaTheme.eyebrow(8 * scale, weight: .bold))
                        .foregroundStyle(CinemaTheme.cinemaObsidian)
                        .padding(.horizontal, 7 * scale)
                        .padding(.vertical, 3 * scale)
                        .background(CinemaTheme.kodakGold)
                        .clipShape(RoundedRectangle(cornerRadius: 3 * scale))

                    Text(summary.directorTitle)
                        .font(CinemaTheme.editorialSerif(22 * scale, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                        .lineSpacing(3 * scale)

                    HStack(spacing: 14 * scale) {
                        cardMetric(title: "專注片場", value: "\(summary.totalFocusMinutes)m", scale: scale)
                        cardMetric(title: "擊退衝動", value: "\(summary.totalBlockedImpulses) 次", scale: scale)
                        cardMetric(title: "煞車率", value: "\(summary.selfBrakePercent)%", scale: scale)
                        cardMetric(title: "連勝", value: "\(summary.bestStreakDays)d", scale: scale)
                    }
                    .padding(.vertical, 4 * scale)

                    Rectangle()
                        .fill(CinemaTheme.ivoryInk.opacity(0.22))
                        .frame(height: 0.5)

                    Text("A PHONEBIA REEL OF LIFE ANNUAL ARCHIVE   ·   \(summary.totalPostersDeveloped) POSTERS DEVELOPED")
                        .font(CinemaTheme.heroDisplay(10 * scale, weight: .regular))
                        .foregroundStyle(CinemaTheme.ivoryInk.opacity(0.75))
                        .tracking(0.8 * scale)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(18 * scale)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay {
                if mode != .fullBleedExport {
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .strokeBorder(CinemaTheme.kodakGold.opacity(0.42), lineWidth: 0.8)
                }
            }
        }
        .aspectRatio(9.0 / 16.0, contentMode: .fit)
    }

    private func cardMetric(title: String, value: String, scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2 * scale) {
            Text(title)
                .font(CinemaTheme.body(9 * scale))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
            Text(value)
                .font(CinemaTheme.numeric(15 * scale, weight: .bold))
                .foregroundStyle(CinemaTheme.kodakGold)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
