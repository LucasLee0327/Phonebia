import SwiftUI

public struct DailiesCardView: View {
    public let card: DailiesCard

    public init(card: DailiesCard) {
        self.card = card
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: card.stickerSymbol)
                        .font(.caption)
                        .foregroundStyle(CinemaTheme.kodakGold)
                    Text("DAILIES · \(card.dayKey)")
                        .font(CinemaTheme.eyebrow(10, weight: .bold))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        .tracking(1.4)
                }
                Spacer()
                Text(card.stickerTitle)
                    .font(CinemaTheme.body(11, weight: .semibold))
                    .foregroundStyle(CinemaTheme.kodakGold)
            }

            EditorialRule()

            HStack(spacing: 0) {
                statColumn(title: "場次", value: "\(card.focusSessions)")
                Spacer()
                statColumn(title: "曝光分鐘", value: "\(card.focusMinutes)m")
                Spacer()
                statColumn(title: "擊退誘惑", value: "\(card.blockedCount)")
            }

            Text(card.note)
                .font(CinemaTheme.editorialSerif(14, weight: .medium))
                .foregroundStyle(CinemaTheme.ivoryInk.opacity(0.92))
                .lineSpacing(4)
        }
        .padding(16)
        .background(CinemaTheme.celluloidSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(CinemaTheme.hairline, lineWidth: 0.7)
        )
    }

    private func statColumn(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(CinemaTheme.body(11, weight: .regular))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
            Text(value)
                .font(CinemaTheme.numeric(20, weight: .semibold))
                .foregroundStyle(CinemaTheme.kodakGold)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
