import SwiftUI

public struct DailiesCardView: View {
    public let card: DailiesCard

    public init(card: DailiesCard) {
        self.card = card
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Clapperboard top slate
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: card.stickerSymbol)
                        .font(.caption)
                        .foregroundStyle(CinemaTheme.cinemaObsidian)
                    Text("DAILIES · \(card.dayKey)")
                        .font(CinemaTheme.mono(10, weight: .bold))
                        .foregroundStyle(CinemaTheme.cinemaObsidian)
                }
                Spacer()
                Text(card.stickerTitle)
                    .font(CinemaTheme.mono(10, weight: .bold))
                    .foregroundStyle(CinemaTheme.cinemaObsidian)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                LinearGradient(
                    colors: [CinemaTheme.kodakGold, CinemaTheme.orangeAccent],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    statPill(title: "場次", value: "\(card.focusSessions)")
                    statPill(title: "曝光分鐘", value: "\(card.focusMinutes)m")
                    statPill(title: "擊退誘惑", value: "\(card.blockedCount)")
                }

                Text(card.note)
                    .font(CinemaTheme.serif(13, weight: .medium))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .lineSpacing(3)
            }
            .padding(12)
            .background(CinemaTheme.elevatedReel)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(CinemaTheme.kodakGold.opacity(0.4), lineWidth: 1)
        )
    }

    private func statPill(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(CinemaTheme.mono(9))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
            Text(value)
                .font(CinemaTheme.mono(16, weight: .bold))
                .foregroundStyle(CinemaTheme.kodakGold)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(CinemaTheme.celluloidSurface)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
