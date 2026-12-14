import SwiftUI
import UIKit

public struct PosterDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared
    @State private var currentPoster: CinemaPoster

    public init(poster: CinemaPoster) {
        self._currentPoster = State(initialValue: poster)
    }

    private var unlockedStyles: [PosterGenreStyle] {
        let set = PosterEngine.evaluateUnlockedStyles(in: store.state)
        return PosterGenreStyle.allCases.filter { set.contains($0) }
    }

    private var rarityColor: Color {
        CinemaTheme.color(fromHex: currentPoster.rarity.accentHex)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    PosterCanvasView(poster: currentPoster, mode: .detailPreview)
                        .frame(maxWidth: 320)
                        .frame(maxWidth: .infinity)
                        .shadow(color: Color.black.opacity(0.65), radius: 22, y: 12)

                    // Rarity & Edition Seal Bar
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(currentPoster.rarity.editionCode)
                                    .font(CinemaTheme.eyebrow(10, weight: .bold))
                                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(rarityColor)
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                Text(currentPoster.rarity.displayName)
                                    .font(CinemaTheme.body(15, weight: .semibold))
                                    .foregroundStyle(CinemaTheme.ivoryInk)
                            }
                            Text(currentPoster.rarity.criteriaDescription)
                                .font(CinemaTheme.body(12))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        Spacer()
                    }

                    if currentPoster.isSeizedNG {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("海報目前處於「NG 待補拍」扣押狀態")
                                .font(CinemaTheme.body(14, weight: .semibold))
                                .foregroundStyle(CinemaTheme.safelightRed)
                            Text("當日觸發 L3 懲戒後，海報會暫時蓋上紅封條；完成一次 L3 閃卡／承諾句／180s 導流贖回後將永久顯影。")
                                .font(CinemaTheme.body(12))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(CinemaTheme.safelightRed.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(CinemaTheme.safelightRed.opacity(0.45), lineWidth: 0.7)
                        )
                    }

                    if !currentPoster.isSeizedNG, let rendered = renderShareUIImage() {
                        ShareLink(
                            item: Image(uiImage: rendered),
                            preview: SharePreview(currentPoster.title, image: Image(uiImage: rendered))
                        ) {
                            Label("匯出 9:16 直角滿版海報至相簿 / 分享", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(CinemaActionButtonStyle())
                    }

                    EditorialRule()

                    VStack(alignment: .leading, spacing: 14) {
                        EditorialSectionHeader("DARKROOM", title: "切換已解鎖流派與排版風格")

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(unlockedStyles) { style in
                                    let selected = currentPoster.genreStyle == style
                                    Button {
                                        applyChange(template: currentPoster.layoutTemplate, style: style)
                                    } label: {
                                        Text(style.displayName)
                                            .font(CinemaTheme.body(12, weight: selected ? .semibold : .regular))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(selected ? CinemaTheme.kodakGold : CinemaTheme.celluloidSurface)
                                            .foregroundStyle(selected ? CinemaTheme.cinemaObsidian : CinemaTheme.ivoryInk)
                                            .clipShape(Capsule())
                                            .overlay(
                                                Capsule().strokeBorder(CinemaTheme.hairline, lineWidth: selected ? 0 : 0.6)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(PosterLayoutTemplate.allCases) { template in
                                    let selected = currentPoster.layoutTemplate == template
                                    Button {
                                        applyChange(template: template, style: currentPoster.genreStyle)
                                    } label: {
                                        Text(template.displayName)
                                            .font(CinemaTheme.body(12, weight: selected ? .semibold : .regular))
                                            .padding(.horizontal, 11)
                                            .padding(.vertical, 7)
                                            .background(selected ? CinemaTheme.elevatedReel : CinemaTheme.celluloidSurface)
                                            .foregroundStyle(selected ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .strokeBorder(selected ? CinemaTheme.kodakGold.opacity(0.55) : CinemaTheme.hairline, lineWidth: 0.7)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("暗房海報顯影室")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                        .foregroundStyle(CinemaTheme.ivoryInk)
                }
            }
        }
    }

    private func applyChange(template: PosterLayoutTemplate, style: PosterGenreStyle) {
        HapticAlarmEngine.shared.playHardwareClick()
        currentPoster.layoutTemplate = template
        currentPoster.genreStyle = style
        currentPoster.artworkAssetName = PosterArtworkCatalog.selectAssetName(
            for: style,
            rarity: currentPoster.rarity,
            dayKey: currentPoster.dayKey
        )
        if currentPoster.dayKey == PosterEngine.dayKey(for: Date()) {
            let updated = store.developTonightPoster(preferredTemplate: template, preferredStyle: style)
            currentPoster = updated
        }
    }

    @MainActor
    private func renderShareUIImage() -> UIImage? {
        let renderer = ImageRenderer(
            content: PosterCanvasView(poster: currentPoster, mode: .fullBleedExport)
                .frame(width: 360, height: 640)
        )
        renderer.scale = 3.0
        return renderer.uiImage
    }
}
