import SwiftUI
import UIKit

public enum PosterRenderMode: Sendable {
    case galleryThumbnail
    case detailPreview
    case fullBleedExport
}

public struct PosterCanvasView: View {
    public let poster: CinemaPoster
    public var mode: PosterRenderMode

    public init(poster: CinemaPoster, mode: PosterRenderMode = .detailPreview) {
        self.poster = poster
        self.mode = mode
    }

    private var bgTop: Color { CinemaTheme.color(fromHex: poster.genreStyle.bgTopHex) }
    private var bgBottom: Color { CinemaTheme.color(fromHex: poster.genreStyle.bgBottomHex) }
    private var accent: Color { CinemaTheme.color(fromHex: poster.genreStyle.accentHex) }
    private var secondary: Color { CinemaTheme.color(fromHex: poster.genreStyle.secondaryAccentHex) }
    private var ink: Color { CinemaTheme.color(fromHex: poster.genreStyle.inkHex) }
    private var rarityAccent: Color { CinemaTheme.color(fromHex: poster.rarity.accentHex) }

    private var cornerRadius: CGFloat {
        switch mode {
        case .fullBleedExport: return 0
        case .galleryThumbnail: return 10
        case .detailPreview: return 12
        }
    }

    public var body: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            let scale = w / 320.0

            ZStack {
                LinearGradient(colors: [bgTop, bgBottom], startPoint: .topLeading, endPoint: .bottomTrailing)

                backgroundArtLayer(scale: scale)
                    .colorEffect(
                        ShaderLibrary.filmGrain(
                            .float2(Float(geo.size.width), Float(geo.size.height)),
                            .float(Float(abs(poster.dayKey.hashValue % 97)) + 1.0),
                            .float(0.035)
                        )
                    )
                    .blur(radius: poster.isSeizedNG ? 10 : 0)

                if mode == .galleryThumbnail {
                    thumbnailTypographyOverlay(scale: scale)
                } else {
                    posterTypographyLayer(scale: scale)
                }

                if poster.isSeizedNG {
                    ngSeizedOverlay(scale: scale)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                if mode != .fullBleedExport {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(rarityAccent.opacity(poster.rarity.tierRank >= 3 ? 0.42 : 0.20), lineWidth: 0.8)
                }
            }
        }
        .aspectRatio(9.0 / 16.0, contentMode: .fit)
    }

    // MARK: - Key Visual Layer (Nano Banana Photographic Key Art or Procedural Contact Sheet)

    @ViewBuilder
    private func backgroundArtLayer(scale: CGFloat) -> some View {
        if poster.layoutTemplate != .filmContactSheet,
           let assetName = poster.artworkAssetName,
           let uiImage = UIImage(named: assetName) {
            ZStack {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()

                // Controlled top & bottom scrims so editorial typography always reads cleanly
                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [Color.black.opacity(0.68), Color.black.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 150 * scale)

                    Spacer()

                    LinearGradient(
                        colors: [Color.black.opacity(0.0), Color.black.opacity(0.62), Color.black.opacity(0.90)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 290 * scale)
                }
            }
        } else if poster.layoutTemplate == .filmContactSheet {
            proceduralContactSheetArtwork(scale: scale)
        } else {
            proceduralAfterimageArtwork(scale: scale)
        }
    }

    private func proceduralAfterimageArtwork(scale: CGFloat) -> some View {
        ZStack {
            Canvas { context, size in
                // Diagonal projected light beam with soft emulsion falloff
                var beam = Path()
                beam.move(to: CGPoint(x: size.width * 0.08, y: size.height * 0.14))
                beam.addLine(to: CGPoint(x: size.width * 0.96, y: size.height * 0.56))
                beam.addLine(to: CGPoint(x: size.width * 0.96, y: size.height * 0.72))
                beam.addLine(to: CGPoint(x: size.width * 0.08, y: size.height * 0.24))
                beam.closeSubpath()

                context.drawLayer { layerCtx in
                    layerCtx.addFilter(.blur(radius: 26 * scale))
                    layerCtx.fill(
                        beam,
                        with: .linearGradient(
                            Gradient(colors: [accent.opacity(0.45), secondary.opacity(0.18), Color.clear]),
                            startPoint: CGPoint(x: 0, y: size.height * 0.16),
                            endPoint: CGPoint(x: size.width, y: size.height * 0.68)
                        )
                    )
                }

                // Subtle silver-halide horizon slit
                let horizonY = size.height * 0.44
                let slitRect = CGRect(x: size.width * 0.12, y: horizonY, width: size.width * 0.76, height: 1.5 * scale)
                context.fill(Path(slitRect), with: .color(accent.opacity(0.45)))
            }

            LinearGradient(
                colors: [Color.black.opacity(0.35), Color.clear, Color.black.opacity(0.84)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private func proceduralContactSheetArtwork(scale: CGFloat) -> some View {
        VStack(spacing: 10 * scale) {
            Spacer().frame(height: 46 * scale)
            SprocketRailView()
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 6 * scale), GridItem(.flexible(), spacing: 6 * scale)], spacing: 6 * scale) {
                ForEach(0..<4, id: \.self) { idx in
                    let isLit = idx == 0 || poster.focusMinutes >= (idx + 1) * 20
                    ZStack(alignment: .bottomLeading) {
                        RoundedRectangle(cornerRadius: 3 * scale)
                            .fill(
                                LinearGradient(
                                    colors: isLit
                                        ? [accent.opacity(0.42), secondary.opacity(0.16)]
                                        : [Color.white.opacity(0.05), Color.black.opacity(0.5)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(height: 62 * scale)
                            .overlay(
                                RoundedRectangle(cornerRadius: 3 * scale)
                                    .strokeBorder(accent.opacity(isLit ? 0.45 : 0.14), lineWidth: 0.6)
                            )
                        Text("FRAME 0\(idx + 1)A")
                            .font(CinemaTheme.eyebrow(7 * scale, weight: .semibold))
                            .foregroundStyle(ink.opacity(0.75))
                            .padding(5 * scale)
                    }
                }
            }
            SprocketRailView()
            Spacer()
        }
        .padding(.horizontal, 18 * scale)
    }

    // MARK: - Thumbnail Mode (Readable & Uncluttered)

    private func thumbnailTypographyOverlay(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6 * scale) {
            HStack {
                Text(poster.rarity.englishBadge)
                    .font(CinemaTheme.eyebrow(13 * scale, weight: .bold))
                    .foregroundStyle(rarityAccent)
                    .tracking(1.0)
                Spacer()
            }

            Spacer()

            Text(poster.title)
                .font(CinemaTheme.editorialSerif(26 * scale, weight: .bold))
                .foregroundStyle(ink)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .shadow(color: .black.opacity(0.7), radius: 6, y: 2)

            Text("\(poster.dayKey) · \(poster.focusMinutes)m")
                .font(CinemaTheme.numeric(18 * scale, weight: .medium))
                .foregroundStyle(ink.opacity(0.75))
        }
        .padding(18 * scale)
    }

    // MARK: - Full Detail & Export Typography Layer

    @ViewBuilder
    private func posterTypographyLayer(scale: CGFloat) -> some View {
        switch poster.layoutTemplate {
        case .boldTypographicFullbleed, .festivalLaurelSpotlight, .centeredMinimalOculus:
            verticalArtHouseEditorialLayout(scale: scale)
        case .letterboxWidescreen:
            letterboxWidescreenEditorialLayout(scale: scale)
        default:
            classicFestivalPosterLayout(scale: scale)
        }
    }

    /// Vertical / Centered prestige art-house composition (Criterion / Taipei Film Festival vibe)
    private func verticalArtHouseEditorialLayout(scale: CGFloat) -> some View {
        let stripped = cleanTitle(poster.title)
        let chars = Array(stripped).map(String.init)

        return VStack(spacing: 0) {
            archivalTopHeader(scale: scale)

            Spacer()

            if poster.layoutTemplate == .festivalLaurelSpotlight || poster.rarity.tierRank >= 3 {
                HStack(spacing: 8 * scale) {
                    Image(systemName: "laurel.leading")
                        .font(.system(size: 20 * scale))
                    VStack(spacing: 1 * scale) {
                        Text(poster.rarity.englishBadge)
                            .font(CinemaTheme.eyebrow(7.5 * scale, weight: .bold))
                            .tracking(1.6)
                        Text(poster.genreStyle.englishTag)
                            .font(CinemaTheme.eyebrow(6.5 * scale, weight: .medium))
                            .opacity(0.85)
                    }
                    Image(systemName: "laurel.trailing")
                        .font(.system(size: 20 * scale))
                }
                .foregroundStyle(rarityAccent)
                .padding(.bottom, 10 * scale)
            }

            if poster.layoutTemplate == .boldTypographicFullbleed && chars.count <= 10 {
                // Vertical literary Chinese spine
                VStack(spacing: 1 * scale) {
                    ForEach(Array(chars.enumerated()), id: \.offset) { _, ch in
                        Text(ch)
                            .font(CinemaTheme.editorialSerif(26 * scale, weight: .bold))
                            .foregroundStyle(ink)
                    }
                }
                .shadow(color: .black.opacity(0.75), radius: 10, y: 2)
                .padding(.bottom, 12 * scale)
            } else {
                Text(poster.title)
                    .font(CinemaTheme.editorialSerif(28 * scale, weight: .bold))
                    .foregroundStyle(ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.65)
                    .shadow(color: .black.opacity(0.75), radius: 10, y: 2)
                    .padding(.bottom, 8 * scale)
            }

            Text(poster.subtitle)
                .font(CinemaTheme.body(10.5 * scale, weight: .regular))
                .foregroundStyle(ink.opacity(0.84))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, 12 * scale)
                .padding(.bottom, 14 * scale)

            cinemaBillingBlock(alignment: .center, scale: scale)
        }
        .padding(.horizontal, 22 * scale)
        .padding(.vertical, 22 * scale)
    }

    /// Classic left-aligned editorial festival poster
    private func classicFestivalPosterLayout(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            archivalTopHeader(scale: scale)

            Spacer()

            HStack(spacing: 6 * scale) {
                Text(poster.rarity.editionCode)
                    .font(CinemaTheme.eyebrow(8 * scale, weight: .bold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                    .padding(.horizontal, 6 * scale)
                    .padding(.vertical, 2 * scale)
                    .background(rarityAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 2 * scale))
                Text(poster.rarity.englishBadge)
                    .font(CinemaTheme.eyebrow(8 * scale, weight: .bold))
                    .foregroundStyle(rarityAccent)
                    .tracking(1.4)
            }
            .padding(.bottom, 8 * scale)

            Text(poster.title)
                .font(CinemaTheme.editorialSerif(28 * scale, weight: .bold))
                .foregroundStyle(ink)
                .lineLimit(3)
                .minimumScaleFactor(0.65)
                .shadow(color: .black.opacity(0.75), radius: 8, y: 2)
                .padding(.bottom, 8 * scale)

            Rectangle()
                .fill(rarityAccent.opacity(0.7))
                .frame(width: 44 * scale, height: 1.5 * scale)
                .padding(.bottom, 8 * scale)

            Text(poster.subtitle)
                .font(CinemaTheme.body(11 * scale, weight: .regular))
                .foregroundStyle(ink.opacity(0.84))
                .lineLimit(3)
                .lineSpacing(2 * scale)
                .padding(.bottom, 14 * scale)

            cinemaBillingBlock(alignment: .leading, scale: scale)
        }
        .padding(.horizontal, 22 * scale)
        .padding(.vertical, 22 * scale)
    }

    /// Anamorphic 2.39:1 Letterbox Cinema Frame
    private func letterboxWidescreenEditorialLayout(scale: CGFloat) -> some View {
        VStack(spacing: 0) {
            Color.black
                .frame(height: 68 * scale)
                .overlay(alignment: .bottom) {
                    HStack {
                        Text("ANAMORPHIC 2.39:1 · \(poster.rarity.englishBadge)")
                            .font(CinemaTheme.eyebrow(7.5 * scale, weight: .bold))
                            .foregroundStyle(rarityAccent)
                            .tracking(1.2)
                        Spacer()
                        Text(poster.dayKey)
                            .font(CinemaTheme.eyebrow(7.5 * scale))
                            .foregroundStyle(ink.opacity(0.65))
                    }
                    .padding(.horizontal, 18 * scale)
                    .padding(.bottom, 10 * scale)
                }

            Spacer()

            VStack(spacing: 8 * scale) {
                Text(poster.title)
                    .font(CinemaTheme.editorialSerif(25 * scale, weight: .bold))
                    .foregroundStyle(ink)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                    .shadow(color: .black.opacity(0.8), radius: 8)
                Text(poster.subtitle)
                    .font(CinemaTheme.body(10.5 * scale))
                    .foregroundStyle(ink.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18 * scale)
            }
            .padding(.bottom, 18 * scale)

            Color.black
                .frame(height: 82 * scale)
                .overlay {
                    cinemaBillingBlock(alignment: .center, scale: scale)
                        .padding(.horizontal, 18 * scale)
                }
        }
    }

    private func archivalTopHeader(scale: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("PHONEBIA ARCHIVE · \(poster.genreStyle.englishTag)")
                .font(CinemaTheme.eyebrow(7.5 * scale, weight: .semibold))
                .foregroundStyle(ink.opacity(0.75))
                .tracking(1.3)
            Spacer()
            Text(poster.dayKey)
                .font(CinemaTheme.eyebrow(7.5 * scale, weight: .medium))
                .foregroundStyle(ink.opacity(0.72))
        }
    }

    /// Multi-line condensed movie billing block (no 8pt mono Chinese distortion)
    private func cinemaBillingBlock(alignment: HorizontalAlignment, scale: CGFloat) -> some View {
        VStack(alignment: alignment, spacing: 4 * scale) {
            Rectangle()
                .fill(ink.opacity(0.22))
                .frame(height: 0.5)
                .padding(.bottom, 2 * scale)

            Text("A PHONEBIA REEL OF LIFE PRODUCTION   DIRECTED BY YOU")
                .font(CinemaTheme.heroDisplay(10 * scale, weight: .regular))
                .foregroundStyle(ink.opacity(0.72))
                .tracking(1.0 * scale)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Text("\(poster.focusMinutes) MIN EXPOSED   ·   \(poster.blockedCount) IMPULSES DEFLECTED   ·   \(poster.soberPercent)% SOBER   ·   \(poster.rarity.editionCode)")
                .font(CinemaTheme.heroDisplay(11 * scale, weight: .semibold))
                .foregroundStyle(rarityAccent)
                .tracking(0.8 * scale)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .leading)
    }

    private func ngSeizedOverlay(scale: CGFloat) -> some View {
        ZStack {
            Color.black.opacity(0.56)
            VStack(spacing: 8 * scale) {
                Text("NG · 待補拍")
                    .font(CinemaTheme.editorialSerif(24 * scale, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16 * scale)
                    .padding(.vertical, 8 * scale)
                    .background(CinemaTheme.safelightRed.opacity(0.92))
                    .overlay(
                        Rectangle()
                            .strokeBorder(Color.white.opacity(0.7), lineWidth: 1 * scale)
                    )
                    .rotationEffect(.degrees(-8))
                Text("SEIZED BY L3 BREACH · 贖回後顯影")
                    .font(CinemaTheme.eyebrow(8 * scale, weight: .bold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .tracking(1.1)
            }
        }
    }

    private func cleanTitle(_ raw: String) -> String {
        raw.replacingOccurrences(of: "《", with: "").replacingOccurrences(of: "》", with: "")
    }
}
