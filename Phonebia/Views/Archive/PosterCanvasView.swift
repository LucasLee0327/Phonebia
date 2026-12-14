import SwiftUI

public struct PosterCanvasView: View {
    public let poster: CinemaPoster

    public init(poster: CinemaPoster) {
        self.poster = poster
    }

    private var bgTop: Color { CinemaTheme.color(fromHex: poster.genreStyle.bgTopHex) }
    private var bgBottom: Color { CinemaTheme.color(fromHex: poster.genreStyle.bgBottomHex) }
    private var accent: Color { CinemaTheme.color(fromHex: poster.genreStyle.accentHex) }
    private var secondary: Color { CinemaTheme.color(fromHex: poster.genreStyle.secondaryAccentHex) }
    private var ink: Color { CinemaTheme.color(fromHex: poster.genreStyle.inkHex) }

    public var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let scale = max(0.35, w / 320.0)

            ZStack {
                LinearGradient(colors: [bgTop, bgBottom], startPoint: .topLeading, endPoint: .bottomTrailing)

                artworkLayer(scale: scale)
                    .blur(radius: poster.isSeizedNG ? 9 : 0)

                if poster.isSeizedNG {
                    ngSeizedOverlay(scale: scale)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                    .strokeBorder(accent.opacity(0.38), lineWidth: 1)
            )
        }
        .aspectRatio(9.0 / 16.0, contentMode: .fit)
    }

    @ViewBuilder
    private func artworkLayer(scale: CGFloat) -> some View {
        switch poster.layoutTemplate {
        case .centeredMinimalOculus:
            centeredMinimalOculusLayout(scale: scale)
        case .tealOrangeSplit:
            tealOrangeSplitLayout(scale: scale)
        case .diagonalStillFrame:
            diagonalStillFrameLayout(scale: scale)
        case .boldTypographicFullbleed:
            boldTypographicLayout(scale: scale)
        case .vintageDuotonePrint:
            vintageDuotoneLayout(scale: scale)
        case .letterboxWidescreen:
            letterboxWidescreenLayout(scale: scale)
        case .swissGridEditorial:
            swissGridLayout(scale: scale)
        case .filmContactSheet:
            filmContactSheetLayout(scale: scale)
        case .archivalTicketStub:
            archivalTicketStubLayout(scale: scale)
        case .festivalLaurelSpotlight:
            festivalLaurelLayout(scale: scale)
        }
    }

    // 1. Centered Minimal Oculus
    private func centeredMinimalOculusLayout(scale: CGFloat) -> some View {
        VStack(spacing: 12 * scale) {
            topHeader(scale: scale)
            Spacer()
            ZStack {
                Circle()
                    .strokeBorder(accent.opacity(0.45), lineWidth: 2 * scale)
                    .frame(width: 170 * scale, height: 170 * scale)
                Circle()
                    .fill(
                        RadialGradient(colors: [accent.opacity(0.35), secondary.opacity(0.08)], center: .center, startRadius: 8, endRadius: 85 * scale)
                    )
                    .frame(width: 144 * scale, height: 144 * scale)
                VStack(spacing: 4 * scale) {
                    Text("\(poster.soberPercent)%")
                        .font(CinemaTheme.mono(30 * scale, weight: .bold))
                        .foregroundStyle(ink)
                    Text("SOBER FRAME")
                        .font(CinemaTheme.mono(8 * scale, weight: .bold))
                        .foregroundStyle(accent)
                }
            }
            Spacer()
            titleAndCreditFooter(alignment: .center, scale: scale)
        }
        .padding(18 * scale)
    }

    // 2. Teal & Orange Split
    private func tealOrangeSplitLayout(scale: CGFloat) -> some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(colors: [accent.opacity(0.82), accent.opacity(0.35)], startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 6 * scale) {
                    Text(poster.dayKey)
                        .font(CinemaTheme.mono(10 * scale, weight: .bold))
                        .foregroundStyle(CinemaTheme.cinemaObsidian)
                    Text(poster.title)
                        .font(CinemaTheme.serif(24 * scale, weight: .bold))
                        .foregroundStyle(CinemaTheme.cinemaObsidian)
                        .minimumScaleFactor(0.65)
                }
                .padding(18 * scale)
            }
            .frame(maxHeight: .infinity)

            ZStack(alignment: .topLeading) {
                secondary.opacity(0.28)
                VStack(alignment: .leading, spacing: 10 * scale) {
                    Text(poster.subtitle)
                        .font(CinemaTheme.serif(13 * scale, weight: .medium))
                        .foregroundStyle(ink)
                    Spacer()
                    creditLine(scale: scale)
                }
                .padding(18 * scale)
            }
            .frame(maxHeight: .infinity)
        }
    }

    // 3. Diagonal Still Frame
    private func diagonalStillFrameLayout(scale: CGFloat) -> some View {
        ZStack {
            Rectangle()
                .fill(accent.opacity(0.18))
                .rotationEffect(.degrees(-12))
                .scaleEffect(1.3)
                .offset(y: -40 * scale)

            VStack(alignment: .leading, spacing: 12 * scale) {
                topHeader(scale: scale)
                Spacer()
                Rectangle()
                    .fill(secondary.opacity(0.45))
                    .frame(height: 110 * scale)
                    .overlay(
                        VStack(spacing: 4 * scale) {
                            Text("35MM STILL")
                                .font(CinemaTheme.mono(9 * scale, weight: .bold))
                                .foregroundStyle(accent)
                            Text("\(poster.focusMinutes) MIN EXPOSED")
                                .font(CinemaTheme.mono(18 * scale, weight: .bold))
                                .foregroundStyle(ink)
                        }
                    )
                    .rotationEffect(.degrees(-2.5))
                Spacer()
                titleAndCreditFooter(alignment: .leading, scale: scale)
            }
            .padding(18 * scale)
        }
    }

    // 4. Bold Typographic Full-Bleed
    private func boldTypographicLayout(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            Text(poster.genreStyle.englishTag)
                .font(CinemaTheme.mono(9 * scale, weight: .bold))
                .foregroundStyle(accent)
            Spacer()
            Text(poster.title)
                .font(CinemaTheme.serif(34 * scale, weight: .black))
                .foregroundStyle(ink)
                .lineLimit(4)
                .minimumScaleFactor(0.5)
            Rectangle()
                .fill(accent)
                .frame(width: 56 * scale, height: 3 * scale)
            Text(poster.subtitle)
                .font(CinemaTheme.serif(12 * scale, weight: .medium))
                .foregroundStyle(ink.opacity(0.84))
            Spacer()
            creditLine(scale: scale)
        }
        .padding(20 * scale)
    }

    // 5. Vintage Duotone Print
    private func vintageDuotoneLayout(scale: CGFloat) -> some View {
        VStack(spacing: 12 * scale) {
            RoundedRectangle(cornerRadius: 6 * scale)
                .strokeBorder(accent, lineWidth: 1.5 * scale)
                .overlay(
                    VStack(spacing: 10 * scale) {
                        topHeader(scale: scale)
                        Spacer()
                        Image(systemName: "film.stack.fill")
                            .font(.system(size: 46 * scale))
                            .foregroundStyle(accent)
                        Text("NO. \(poster.dayKey)")
                            .font(CinemaTheme.mono(11 * scale, weight: .bold))
                            .foregroundStyle(secondary)
                        Spacer()
                        titleAndCreditFooter(alignment: .center, scale: scale)
                    }
                    .padding(14 * scale)
                )
        }
        .padding(14 * scale)
    }

    // 6. Letterbox Widescreen
    private func letterboxWidescreenLayout(scale: CGFloat) -> some View {
        VStack(spacing: 0) {
            Color.black.frame(height: 62 * scale)
                .overlay(
                    HStack {
                        Text("ANAMORPHIC 2.39:1")
                            .font(CinemaTheme.mono(8 * scale, weight: .bold))
                            .foregroundStyle(accent)
                        Spacer()
                        Text(poster.dayKey)
                            .font(CinemaTheme.mono(8 * scale))
                            .foregroundStyle(ink.opacity(0.7))
                    }
                    .padding(.horizontal, 16 * scale)
                )

            Spacer()

            VStack(spacing: 10 * scale) {
                Text(poster.title)
                    .font(CinemaTheme.serif(24 * scale, weight: .bold))
                    .foregroundStyle(ink)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.65)
                Text(poster.subtitle)
                    .font(CinemaTheme.serif(11 * scale, weight: .medium))
                    .foregroundStyle(ink.opacity(0.82))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 18 * scale)

            Spacer()

            Color.black.frame(height: 68 * scale)
                .overlay(
                    creditLine(scale: scale)
                        .padding(.horizontal, 16 * scale)
                )
        }
    }

    // 7. Swiss Grid Editorial
    private func swissGridLayout(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            HStack {
                Text("REEL // \(poster.dayKey)")
                    .font(CinemaTheme.mono(9 * scale, weight: .bold))
                    .foregroundStyle(accent)
                Spacer()
                Text("TEMPLATE 07")
                    .font(CinemaTheme.mono(9 * scale))
                    .foregroundStyle(ink.opacity(0.6))
            }
            Divider().overlay(accent.opacity(0.4))

            HStack(spacing: 8 * scale) {
                gridMetric("FOCUS", "\(poster.focusMinutes)m", scale: scale)
                gridMetric("BLOCKED", "\(poster.blockedCount)", scale: scale)
                gridMetric("SOBER", "\(poster.soberPercent)%", scale: scale)
            }

            Divider().overlay(accent.opacity(0.4))
            Spacer()
            titleAndCreditFooter(alignment: .leading, scale: scale)
        }
        .padding(18 * scale)
    }

    private func gridMetric(_ label: String, _ value: String, scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2 * scale) {
            Text(label)
                .font(CinemaTheme.mono(8 * scale))
                .foregroundStyle(ink.opacity(0.65))
            Text(value)
                .font(CinemaTheme.mono(16 * scale, weight: .bold))
                .foregroundStyle(accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // 8. Film Contact Sheet
    private func filmContactSheetLayout(scale: CGFloat) -> some View {
        VStack(spacing: 10 * scale) {
            topHeader(scale: scale)
            SprocketRailView()
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6 * scale) {
                ForEach(0..<4, id: \.self) { idx in
                    RoundedRectangle(cornerRadius: 4 * scale)
                        .fill(idx % 2 == 0 ? accent.opacity(0.22) : secondary.opacity(0.22))
                        .frame(height: 52 * scale)
                        .overlay(
                            Text("FRM 0\(idx + 1)")
                                .font(CinemaTheme.mono(9 * scale, weight: .bold))
                                .foregroundStyle(ink.opacity(0.8))
                        )
                }
            }
            SprocketRailView()
            Spacer()
            titleAndCreditFooter(alignment: .leading, scale: scale)
        }
        .padding(16 * scale)
    }

    // 9. Archival Ticket Stub
    private func archivalTicketStubLayout(scale: CGFloat) -> some View {
        VStack(spacing: 12 * scale) {
            topHeader(scale: scale)
            Spacer()
            VStack(spacing: 10 * scale) {
                Text("ADMIT ONE · PHONEBIA CINEMA")
                    .font(CinemaTheme.mono(9 * scale, weight: .bold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                Text(poster.title)
                    .font(CinemaTheme.serif(20 * scale, weight: .bold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.65)
                Text("\(poster.dayKey) · \(poster.focusMinutes)m FOCUS")
                    .font(CinemaTheme.mono(10 * scale, weight: .bold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian.opacity(0.75))
            }
            .padding(16 * scale)
            .frame(maxWidth: .infinity)
            .background(accent)
            .clipShape(RoundedRectangle(cornerRadius: 10 * scale))
            Spacer()
            creditLine(scale: scale)
        }
        .padding(18 * scale)
    }

    // 10. Festival Laurel Spotlight
    private func festivalLaurelLayout(scale: CGFloat) -> some View {
        VStack(spacing: 12 * scale) {
            topHeader(scale: scale)
            Spacer()
            HStack(spacing: 8 * scale) {
                Image(systemName: "laurel.leading")
                    .font(.system(size: 30 * scale))
                    .foregroundStyle(accent)
                VStack(spacing: 4 * scale) {
                    Text("OFFICIAL SELECTION")
                        .font(CinemaTheme.mono(8 * scale, weight: .bold))
                        .foregroundStyle(accent)
                    Text(poster.genreStyle.displayName)
                        .font(CinemaTheme.serif(13 * scale, weight: .bold))
                        .foregroundStyle(ink)
                }
                Image(systemName: "laurel.trailing")
                    .font(.system(size: 30 * scale))
                    .foregroundStyle(accent)
            }
            Spacer()
            titleAndCreditFooter(alignment: .center, scale: scale)
        }
        .padding(18 * scale)
    }

    // MARK: - Shared Poster Elements

    private func topHeader(scale: CGFloat) -> some View {
        HStack {
            Text(poster.genreStyle.englishTag)
                .font(CinemaTheme.mono(8.5 * scale, weight: .bold))
                .foregroundStyle(accent)
            Spacer()
            Text(poster.dayKey)
                .font(CinemaTheme.mono(8.5 * scale))
                .foregroundStyle(ink.opacity(0.7))
        }
    }

    private func titleAndCreditFooter(alignment: HorizontalAlignment, scale: CGFloat) -> some View {
        let textAlignment: TextAlignment = alignment == .center ? .center : .leading
        return VStack(alignment: alignment, spacing: 6 * scale) {
            Text(poster.title)
                .font(CinemaTheme.serif(21 * scale, weight: .bold))
                .foregroundStyle(ink)
                .multilineTextAlignment(textAlignment)
                .minimumScaleFactor(0.65)
            Text(poster.subtitle)
                .font(CinemaTheme.serif(11 * scale, weight: .medium))
                .foregroundStyle(ink.opacity(0.8))
                .multilineTextAlignment(textAlignment)
                .lineLimit(3)
            creditLine(scale: scale)
                .padding(.top, 4 * scale)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .leading)
    }

    private func creditLine(scale: CGFloat) -> some View {
        Text(poster.directorCredit)
            .font(CinemaTheme.mono(8 * scale, weight: .medium))
            .foregroundStyle(accent.opacity(0.92))
            .lineLimit(2)
            .minimumScaleFactor(0.75)
    }

    private func ngSeizedOverlay(scale: CGFloat) -> some View {
        ZStack {
            Color.black.opacity(0.45)

            VStack(spacing: 8 * scale) {
                Text("NG 待補拍")
                    .font(CinemaTheme.mono(22 * scale, weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16 * scale)
                    .padding(.vertical, 8 * scale)
                    .background(CinemaTheme.safelightRed)
                    .clipShape(RoundedRectangle(cornerRadius: 6 * scale))
                    .rotationEffect(.degrees(-8))

                Text("完成 L3 贖回即刻顯影（永不銷毀）")
                    .font(CinemaTheme.mono(9 * scale, weight: .bold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .padding(.horizontal, 10 * scale)
                    .padding(.vertical, 4 * scale)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Capsule())
            }
        }
    }
}
