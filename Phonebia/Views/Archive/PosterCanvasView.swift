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
    public var tiltX: Double
    public var tiltY: Double
    public var hideTypography: Bool

    public init(
        poster: CinemaPoster,
        mode: PosterRenderMode = .detailPreview,
        tiltX: Double = 0,
        tiltY: Double = 0,
        hideTypography: Bool = false
    ) {
        self.poster = poster
        self.mode = mode
        self.tiltX = tiltX
        self.tiltY = tiltY
        self.hideTypography = hideTypography
    }

    private var themeDef: PosterThemeDefinition {
        poster.resolvedThemeDefinition
    }

    private var bgTop: Color { CinemaTheme.color(fromHex: themeDef.bgTopHex) }
    private var bgBottom: Color { CinemaTheme.color(fromHex: themeDef.bgBottomHex) }
    private var accent: Color { CinemaTheme.color(fromHex: themeDef.accentHex) }
    private var secondary: Color { CinemaTheme.color(fromHex: themeDef.secondaryAccentHex) }
    private var ink: Color { CinemaTheme.color(fromHex: themeDef.inkHex) }
    private var rarityAccent: Color { CinemaTheme.color(fromHex: poster.rarity.accentHex) }

    private var cornerRadius: CGFloat {
        switch mode {
        case .fullBleedExport: return 0
        case .galleryThumbnail: return 10
        case .detailPreview: return 12
        }
    }

    private var seedFloat: Float {
        Float(PosterEngine.stableHash(poster.dayKey) % 97) + 1.0
    }

    private var topScrim: Double {
        poster.topScrimOpacity ?? 0.40
    }

    private var bottomScrim: Double {
        min(0.70, poster.bottomScrimOpacity ?? 0.56)
    }

    public var body: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            let scale = w / 320.0
            let layout = poster.layoutTemplate.canonicalLayout

            ZStack {
                LinearGradient(colors: [bgTop, bgBottom], startPoint: .topLeading, endPoint: .bottomTrailing)

                if layout == .swissGalleryMatting && !hideTypography {
                    swissGalleryMattingLayout(scale: scale, size: geo.size)
                } else if layout == .premiereTicketStub && !hideTypography {
                    premiereTicketStubLayout(scale: scale, size: geo.size)
                } else {
                    backgroundArtLayer(scale: scale, suppressScrim: hideTypography)
                        .colorEffect(
                            ShaderLibrary.filmGrain(
                                .float2(Float(geo.size.width), Float(geo.size.height)),
                                .float(seedFloat),
                                .float(poster.rarity == .standard ? 0.040 : 0.028)
                            )
                        )
                        .blur(radius: poster.isSeizedNG ? 10 : 0)

                    if !hideTypography {
                        if mode == .galleryThumbnail {
                            thumbnailTypographyOverlay(scale: scale)
                        } else {
                            posterTypographyLayer(layout: layout, scale: scale)
                        }
                    }
                }

                if !hideTypography && mode != .galleryThumbnail {
                    rarityCraftsmanshipOverlay(scale: scale, size: geo.size)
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
                        .strokeBorder(rarityAccent.opacity(poster.rarity.tierRank >= 3 ? 0.55 : 0.22), lineWidth: poster.rarity.tierRank >= 3 ? 1.1 : 0.8)
                }
            }
        }
        .aspectRatio(9.0 / 16.0, contentMode: .fit)
    }

    // MARK: - Artwork Layer

    @ViewBuilder
    private func backgroundArtLayer(scale: CGFloat, suppressScrim: Bool = false) -> some View {
        if let assetName = poster.artworkAssetName,
           let uiImage = RemotePosterAtlasService.shared.loadUIImage(for: assetName) {
            ZStack {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()

                if !suppressScrim {
                    VStack(spacing: 0) {
                        LinearGradient(
                            colors: [Color.black.opacity(topScrim), Color.black.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 140 * scale)

                        Spacer()

                        LinearGradient(
                            colors: [Color.black.opacity(0.0), Color.black.opacity(bottomScrim * 0.65), Color.black.opacity(bottomScrim)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 260 * scale)
                    }
                }
            }
        } else {
            proceduralAfterimageArtwork(scale: scale)
        }
    }

    private func proceduralAfterimageArtwork(scale: CGFloat) -> some View {
        ZStack {
            Canvas { context, size in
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

                let horizonY = size.height * 0.44
                let slitRect = CGRect(x: size.width * 0.12, y: horizonY, width: size.width * 0.76, height: 1.5 * scale)
                context.fill(Path(slitRect), with: .color(accent.opacity(0.45)))
            }

            LinearGradient(
                colors: [Color.black.opacity(0.32), Color.clear, Color.black.opacity(0.72)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    // MARK: - Rarity Craftsmanship Borders & Foil Shimmer

    @ViewBuilder
    private func rarityCraftsmanshipOverlay(scale: CGFloat, size: CGSize) -> some View {
        switch poster.rarity {
        case .standard:
            EmptyView()
        case .silverPrint:
            RoundedRectangle(cornerRadius: max(2, cornerRadius - 4 * scale), style: .continuous)
                .strokeBorder(rarityAccent.opacity(0.26), lineWidth: 0.8 * scale)
                .padding(8 * scale)
        case .festivalSelect:
            RoundedRectangle(cornerRadius: max(2, cornerRadius - 4 * scale), style: .continuous)
                .strokeBorder(rarityAccent.opacity(0.65), lineWidth: 1.0 * scale)
                .padding(8 * scale)
                .colorEffect(
                    ShaderLibrary.goldFoilShimmer(
                        .float2(Float(size.width), Float(size.height)),
                        .float(Float(tiltX)),
                        .float(Float(tiltY)),
                        .float(0.2)
                    )
                )
        case .palmeOr:
            ZStack {
                RoundedRectangle(cornerRadius: max(2, cornerRadius - 4 * scale), style: .continuous)
                    .strokeBorder(rarityAccent.opacity(0.85), lineWidth: 1.2 * scale)
                    .padding(7 * scale)
                RoundedRectangle(cornerRadius: max(2, cornerRadius - 6 * scale), style: .continuous)
                    .strokeBorder(rarityAccent.opacity(0.45), lineWidth: 0.7 * scale)
                    .padding(11 * scale)
            }
            .colorEffect(
                ShaderLibrary.goldFoilShimmer(
                    .float2(Float(size.width), Float(size.height)),
                    .float(Float(tiltX)),
                    .float(Float(tiltY)),
                    .float(0.6)
                )
            )
        }
    }

    // MARK: - Thumbnail Mode

    private func thumbnailTypographyOverlay(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6 * scale) {
            HStack {
                Text(poster.rarity.editionCode)
                    .font(CinemaTheme.eyebrow(12 * scale, weight: .bold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                    .padding(.horizontal, 6 * scale)
                    .padding(.vertical, 2 * scale)
                    .background(rarityAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 3 * scale))
                Spacer()
            }

            Spacer()

            Text(poster.title)
                .font(CinemaTheme.editorialSerif(24 * scale, weight: .bold))
                .foregroundStyle(ink)
                .lineLimit(2)
                .minimumScaleFactor(0.72)
                .shadow(color: .black.opacity(0.75), radius: 6, y: 2)

            Text("\(poster.dayKey) · \(poster.focusMinutes)m")
                .font(CinemaTheme.numeric(16 * scale, weight: .medium))
                .foregroundStyle(ink.opacity(0.8))
        }
        .padding(16 * scale)
    }

    // MARK: - 6 Canonical Distinct Layouts

    @ViewBuilder
    private func posterTypographyLayer(layout: CanonicalPosterLayout, scale: CGFloat) -> some View {
        switch layout {
        case .criterionClassic:
            criterionClassicLayout(scale: scale)
        case .anamorphicWidescreen:
            anamorphicWidescreenLayout(scale: scale)
        case .taipeiVerticalSpine:
            taipeiVerticalSpineLayout(scale: scale)
        case .imaxPalmeEdition:
            imaxPalmeEditionLayout(scale: scale)
        case .swissGalleryMatting, .premiereTicketStub:
            criterionClassicLayout(scale: scale)
        }
    }

    /// 01. Criterion Classic (Left-aligned prestige art-house composition)
    private func criterionClassicLayout(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            archivalTopHeader(scale: scale)

            Spacer()

            HStack(spacing: 6 * scale) {
                Text(poster.rarity.editionCode)
                    .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                    .padding(.horizontal, 6 * scale)
                    .padding(.vertical, 2.5 * scale)
                    .background(rarityAccent)
                    .clipShape(RoundedRectangle(cornerRadius: 2.5 * scale))
                Text(poster.rarity.englishBadge)
                    .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                    .foregroundStyle(rarityAccent)
                    .tracking(1.3)
            }
            .padding(.bottom, 8 * scale)

            Text(poster.title)
                .font(CinemaTheme.editorialSerif(27 * scale, weight: .bold))
                .foregroundStyle(ink)
                .lineLimit(3)
                .minimumScaleFactor(0.7)
                .shadow(color: .black.opacity(0.7), radius: 8, y: 2)
                .padding(.bottom, 8 * scale)

            Rectangle()
                .fill(rarityAccent.opacity(0.8))
                .frame(width: 44 * scale, height: 1.5 * scale)
                .padding(.bottom, 8 * scale)

            Text(poster.subtitle)
                .font(CinemaTheme.body(11 * scale, weight: .regular))
                .foregroundStyle(ink.opacity(0.88))
                .lineLimit(3)
                .lineSpacing(2.5 * scale)
                .padding(.bottom, 14 * scale)

            cinemaBillingBlock(alignment: .leading, scale: scale)
        }
        .padding(.horizontal, 22 * scale)
        .padding(.vertical, 22 * scale)
    }

    /// 02. Anamorphic 2.39:1 Widescreen Letterbox
    private func anamorphicWidescreenLayout(scale: CGFloat) -> some View {
        VStack(spacing: 0) {
            Color.black
                .frame(height: 68 * scale)
                .overlay(alignment: .bottom) {
                    HStack {
                        Text("ANAMORPHIC 2.39:1 · \(poster.rarity.editionCode)")
                            .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                            .foregroundStyle(rarityAccent)
                            .tracking(1.2)
                        Spacer()
                        Text(poster.dayKey)
                            .font(CinemaTheme.eyebrow(8.5 * scale))
                            .foregroundStyle(ink.opacity(0.72))
                    }
                    .padding(.horizontal, 18 * scale)
                    .padding(.bottom, 10 * scale)
                }

            Spacer()

            VStack(spacing: 8 * scale) {
                Text(poster.title)
                    .font(CinemaTheme.editorialSerif(24 * scale, weight: .bold))
                    .foregroundStyle(ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .shadow(color: .black.opacity(0.8), radius: 8)
                Text(poster.subtitle)
                    .font(CinemaTheme.body(10.5 * scale))
                    .foregroundStyle(ink.opacity(0.88))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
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

    /// 03. Taipei Film Festival Smart Vertical Spine (auto-protects long/alphanumeric titles)
    private func taipeiVerticalSpineLayout(scale: CGFloat) -> some View {
        let stripped = cleanTitle(poster.title)
        let containsASCII = stripped.range(of: "[A-Za-z0-9]", options: .regularExpression) != nil
        let canUseVertical = stripped.count <= 7 && !containsASCII

        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3 * scale) {
                    Text(themeDef.englishTag)
                        .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                        .foregroundStyle(rarityAccent)
                        .tracking(1.3)
                    Text(poster.dayKey)
                        .font(CinemaTheme.eyebrow(8 * scale))
                        .foregroundStyle(ink.opacity(0.72))
                    Text(poster.rarity.editionCode)
                        .font(CinemaTheme.eyebrow(8 * scale, weight: .bold))
                        .foregroundStyle(CinemaTheme.cinemaObsidian)
                        .padding(.horizontal, 5 * scale)
                        .padding(.vertical, 2 * scale)
                        .background(rarityAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 2 * scale))
                        .padding(.top, 3 * scale)
                }

                Spacer()

                if canUseVertical {
                    VStack(spacing: 1.5 * scale) {
                        ForEach(Array(stripped.enumerated()), id: \.offset) { _, ch in
                            Text(String(ch))
                                .font(CinemaTheme.editorialSerif(23 * scale, weight: .bold))
                                .foregroundStyle(ink)
                        }
                    }
                    .padding(.horizontal, 10 * scale)
                    .padding(.vertical, 12 * scale)
                    .background(Color.black.opacity(0.42))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4 * scale)
                            .strokeBorder(rarityAccent.opacity(0.4), lineWidth: 0.7 * scale)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 4 * scale))
                    .shadow(color: .black.opacity(0.65), radius: 8, y: 2)
                } else {
                    Text(poster.title)
                        .font(CinemaTheme.editorialSerif(21 * scale, weight: .bold))
                        .foregroundStyle(ink)
                        .multilineTextAlignment(.trailing)
                        .lineLimit(3)
                        .minimumScaleFactor(0.72)
                        .frame(maxWidth: 185 * scale, alignment: .trailing)
                        .padding(.horizontal, 10 * scale)
                        .padding(.vertical, 8 * scale)
                        .background(Color.black.opacity(0.48))
                        .overlay(alignment: .trailing) {
                            Rectangle()
                                .fill(rarityAccent)
                                .frame(width: 2 * scale)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 4 * scale))
                }
            }

            Spacer()

            Text(poster.subtitle)
                .font(CinemaTheme.body(11 * scale))
                .foregroundStyle(ink.opacity(0.9))
                .lineLimit(2)
                .padding(.bottom, 10 * scale)

            cinemaBillingBlock(alignment: .leading, scale: scale)
        }
        .padding(22 * scale)
    }

    /// 04. Swiss Gallery Ivory Paper Matting (Breaks all-black poster fatigue)
    private func swissGalleryMattingLayout(scale: CGFloat, size: CGSize) -> some View {
        let paper = Color(red: 0.949, green: 0.925, blue: 0.882) // #F2ECE1
        let darkInk = Color(red: 0.082, green: 0.078, blue: 0.071)
        let mutedInk = Color(red: 0.36, green: 0.34, blue: 0.31)
        let accentRed = Color(red: 0.61, green: 0.27, blue: 0.16)

        return ZStack {
            paper
            VStack(alignment: .leading, spacing: 10 * scale) {
                VStack(alignment: .leading, spacing: 5 * scale) {
                    HStack {
                        Text("SWISS GALLERY · \(poster.rarity.editionCode)")
                            .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                            .foregroundStyle(accentRed)
                            .tracking(1.2)
                        Spacer()
                        Text(poster.editionSerial ?? poster.dayKey)
                            .font(CinemaTheme.eyebrow(8.5 * scale, weight: .semibold))
                            .foregroundStyle(mutedInk)
                    }

                    Text(poster.title)
                        .font(CinemaTheme.editorialSerif(21 * scale, weight: .bold))
                        .foregroundStyle(darkInk)
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)

                    Text(poster.subtitle)
                        .font(CinemaTheme.body(10 * scale))
                        .foregroundStyle(mutedInk)
                        .lineLimit(2)
                }
                .padding(.bottom, 4 * scale)

                GeometryReader { artGeo in
                    if let assetName = poster.artworkAssetName,
                       let uiImage = RemotePosterAtlasService.shared.loadUIImage(for: assetName) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: artGeo.size.width, height: artGeo.size.height)
                            .clipped()
                            .colorEffect(
                                ShaderLibrary.filmGrain(
                                    .float2(Float(artGeo.size.width), Float(artGeo.size.height)),
                                    .float(seedFloat),
                                    .float(0.025)
                                )
                            )
                    } else {
                        proceduralAfterimageArtwork(scale: scale)
                            .frame(width: artGeo.size.width, height: artGeo.size.height)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 3 * scale))
                .overlay(
                    RoundedRectangle(cornerRadius: 3 * scale)
                        .strokeBorder(darkInk.opacity(0.18), lineWidth: 0.7)
                )

                HStack {
                    Text(poster.englishTitle ?? themeDef.englishTag)
                        .font(CinemaTheme.eyebrow(8.5 * scale, weight: .semibold))
                        .foregroundStyle(darkInk.opacity(0.78))
                        .lineLimit(1)
                    Spacer()
                    Text("\(poster.focusMinutes)m · \(poster.soberPercent)% SOBER")
                        .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                        .foregroundStyle(darkInk)
                }
                .padding(.top, 2 * scale)
            }
            .padding(18 * scale)
        }
    }

    /// 05. Premiere Ticket Stub (Photo top + serrated tear line + archival stub bottom)
    private func premiereTicketStubLayout(scale: CGFloat, size: CGSize) -> some View {
        let stubPaper = Color(red: 0.914, green: 0.882, blue: 0.824) // #E9E1D2
        let darkInk = Color(red: 0.082, green: 0.078, blue: 0.071)

        return VStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                GeometryReader { topGeo in
                    if let assetName = poster.artworkAssetName,
                       let uiImage = RemotePosterAtlasService.shared.loadUIImage(for: assetName) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: topGeo.size.width, height: topGeo.size.height)
                            .clipped()
                    } else {
                        proceduralAfterimageArtwork(scale: scale)
                            .frame(width: topGeo.size.width, height: topGeo.size.height)
                    }
                }

                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.72)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 5 * scale) {
                    HStack {
                        Text("ADMIT ONE · \(poster.rarity.editionCode)")
                            .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                            .foregroundStyle(CinemaTheme.cinemaObsidian)
                            .padding(.horizontal, 7 * scale)
                            .padding(.vertical, 3 * scale)
                            .background(rarityAccent)
                            .clipShape(RoundedRectangle(cornerRadius: 3 * scale))
                        Spacer()
                    }
                    Spacer()
                    Text(poster.title)
                        .font(CinemaTheme.editorialSerif(22 * scale, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)
                        .shadow(color: .black.opacity(0.7), radius: 6)
                }
                .padding(16 * scale)
            }

            // Tear line
            ZStack {
                stubPaper.frame(height: 14 * scale)
                Path { path in
                    path.move(to: CGPoint(x: 10 * scale, y: 7 * scale))
                    path.addLine(to: CGPoint(x: size.width - 10 * scale, y: 7 * scale))
                }
                .stroke(darkInk.opacity(0.32), style: StrokeStyle(lineWidth: 1 * scale, dash: [4 * scale, 3 * scale]))

                HStack {
                    Circle().fill(CinemaTheme.cinemaObsidian).frame(width: 14 * scale, height: 14 * scale).offset(x: -7 * scale)
                    Spacer()
                    Circle().fill(CinemaTheme.cinemaObsidian).frame(width: 14 * scale, height: 14 * scale).offset(x: 7 * scale)
                }
            }

            // Archival Stub
            VStack(spacing: 8 * scale) {
                HStack {
                    Text(themeDef.englishTag)
                        .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                        .foregroundStyle(darkInk)
                    Spacer()
                    Text(poster.dayKey)
                        .font(CinemaTheme.eyebrow(8.5 * scale, weight: .semibold))
                        .foregroundStyle(darkInk.opacity(0.75))
                }

                HStack(spacing: 6 * scale) {
                    stubStatCell(label: "曝光", value: "\(poster.focusMinutes)m", ink: darkInk, scale: scale)
                    stubStatCell(label: "擊退", value: "\(poster.blockedCount)次", ink: darkInk, scale: scale)
                    stubStatCell(label: "清醒", value: "\(poster.soberPercent)%", ink: darkInk, scale: scale)
                }

                // Barcode strip
                HStack(spacing: 2 * scale) {
                    ForEach(0..<22, id: \.self) { i in
                        Rectangle()
                            .fill(darkInk.opacity(0.78))
                            .frame(width: (i % 3 == 0 ? 3 : (i % 2 == 0 ? 1.5 : 1)) * scale, height: 11 * scale)
                    }
                    Spacer()
                    Text(poster.editionSerial ?? "NO. 001")
                        .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                        .foregroundStyle(darkInk)
                }
            }
            .padding(.horizontal, 16 * scale)
            .padding(.top, 4 * scale)
            .padding(.bottom, 14 * scale)
            .background(stubPaper)
        }
    }

    private func stubStatCell(label: String, value: String, ink: Color, scale: CGFloat) -> some View {
        VStack(spacing: 1 * scale) {
            Text(label)
                .font(CinemaTheme.body(8.5 * scale))
                .foregroundStyle(ink.opacity(0.65))
            Text(value)
                .font(CinemaTheme.numeric(12 * scale, weight: .bold))
                .foregroundStyle(ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5 * scale)
        .background(Color.black.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 4 * scale))
    }

    /// 06. 70mm IMAX Palme d'Or Edition (Collector's Laurel + Wax Seal)
    private func imaxPalmeEditionLayout(scale: CGFloat) -> some View {
        VStack(spacing: 0) {
            archivalTopHeader(scale: scale)

            Spacer()

            HStack(spacing: 8 * scale) {
                Image(systemName: "laurel.leading")
                    .font(.system(size: 22 * scale))
                VStack(spacing: 2 * scale) {
                    Text(poster.rarity.englishBadge)
                        .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                        .tracking(1.6)
                    Text(poster.editionSerial ?? "70MM ARCHIVE")
                        .font(CinemaTheme.eyebrow(7.5 * scale, weight: .semibold))
                        .opacity(0.85)
                }
                Image(systemName: "laurel.trailing")
                    .font(.system(size: 22 * scale))
            }
            .foregroundStyle(rarityAccent)
            .padding(.bottom, 10 * scale)

            Text(poster.title)
                .font(CinemaTheme.editorialSerif(27 * scale, weight: .bold))
                .foregroundStyle(ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.68)
                .shadow(color: .black.opacity(0.75), radius: 10, y: 2)
                .padding(.bottom, 8 * scale)

            Text(poster.subtitle)
                .font(CinemaTheme.body(11 * scale))
                .foregroundStyle(ink.opacity(0.88))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, 14 * scale)
                .padding(.bottom, 14 * scale)

            cinemaBillingBlock(alignment: .center, scale: scale)
        }
        .padding(24 * scale)
    }

    // MARK: - Shared Typography Helpers

    private func archivalTopHeader(scale: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("PHONEBIA · \(themeDef.englishTag)")
                .font(CinemaTheme.eyebrow(8.5 * scale, weight: .semibold))
                .foregroundStyle(ink.opacity(0.82))
                .tracking(1.2)
            Spacer()
            if poster.rarity.tierRank >= 2 {
                Text("ISO 400 · \(poster.editionSerial ?? poster.dayKey)")
                    .font(CinemaTheme.eyebrow(8 * scale, weight: .medium))
                    .foregroundStyle(ink.opacity(0.75))
            } else {
                Text(poster.dayKey)
                    .font(CinemaTheme.eyebrow(8 * scale, weight: .medium))
                    .foregroundStyle(ink.opacity(0.75))
            }
        }
    }

    /// Legible two-tier billing block (>= 9pt equivalent on full preview, zero tiny micro-text)
    private func cinemaBillingBlock(alignment: HorizontalAlignment, scale: CGFloat) -> some View {
        VStack(alignment: alignment, spacing: 4 * scale) {
            Rectangle()
                .fill(ink.opacity(0.25))
                .frame(height: 0.6)
                .padding(.bottom, 2 * scale)

            if let englishTitle = poster.englishTitle, !englishTitle.isEmpty {
                Text(englishTitle)
                    .font(CinemaTheme.eyebrow(9 * scale, weight: .semibold))
                    .foregroundStyle(ink.opacity(0.82))
                    .tracking(1.0 * scale)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Text("\(poster.focusMinutes)m EXPOSED · \(poster.blockedCount) DEFLECTED · \(poster.soberPercent)% SOBER")
                .font(CinemaTheme.eyebrow(9.5 * scale, weight: .bold))
                .foregroundStyle(rarityAccent)
                .tracking(0.8 * scale)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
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
                    .font(CinemaTheme.eyebrow(8.5 * scale, weight: .bold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .tracking(1.1)
            }
        }
    }

    private func cleanTitle(_ raw: String) -> String {
        raw.replacingOccurrences(of: "《", with: "").replacingOccurrences(of: "》", with: "")
    }
}
