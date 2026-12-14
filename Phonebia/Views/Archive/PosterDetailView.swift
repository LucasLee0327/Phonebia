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

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    PosterCanvasView(poster: currentPoster)
                        .frame(maxWidth: 320)
                        .shadow(color: Color.black.opacity(0.55), radius: 18, y: 10)

                    if currentPoster.isSeizedNG {
                        CelluloidCard(borderColor: CinemaTheme.safelightRed.opacity(0.7)) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("海報目前處於「NG 待補拍」扣押狀態")
                                    .font(CinemaTheme.rounded(14, weight: .bold))
                                    .foregroundStyle(CinemaTheme.safelightRed)
                                Text("當日觸發 L3 懲戒後，海報會暫時蓋上紅封條；完成一次 L3 閃卡／承諾句／180s 導流贖回後將永久顯影。")
                                    .font(.caption)
                                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                            }
                        }
                    }

                    if !currentPoster.isSeizedNG, let rendered = renderShareUIImage() {
                        ShareLink(
                            item: Image(uiImage: rendered),
                            preview: SharePreview(currentPoster.title, image: Image(uiImage: rendered))
                        ) {
                            Label("匯出 9:16 電影海報至相簿 / 分享", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(CinemaActionButtonStyle())
                    }

                    CelluloidCard {
                        VStack(alignment: .leading, spacing: 12) {
                            ReelSectionHeader("DARKROOM", title: "切換已解鎖流派與構圖版式")

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(unlockedStyles) { style in
                                        let selected = currentPoster.genreStyle == style
                                        Button {
                                            applyChange(template: currentPoster.layoutTemplate, style: style)
                                        } label: {
                                            Text(style.displayName)
                                                .font(CinemaTheme.mono(11, weight: .bold))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 7)
                                                .background(selected ? CinemaTheme.kodakGold : CinemaTheme.elevatedReel)
                                                .foregroundStyle(selected ? CinemaTheme.cinemaObsidian : CinemaTheme.ivoryInk)
                                                .clipShape(Capsule())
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
                                                .font(CinemaTheme.mono(10, weight: .semibold))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 7)
                                                .background(selected ? CinemaTheme.tealAccent : CinemaTheme.elevatedReel)
                                                .foregroundStyle(CinemaTheme.ivoryInk)
                                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("暗房海報顯影室")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
    }

    private func applyChange(template: PosterLayoutTemplate, style: PosterGenreStyle) {
        HapticAlarmEngine.shared.playHardwareClick()
        currentPoster.layoutTemplate = template
        currentPoster.genreStyle = style
        if currentPoster.dayKey == PosterEngine.dayKey(for: Date()) {
            let updated = store.developTonightPoster(preferredTemplate: template, preferredStyle: style)
            currentPoster = updated
        }
    }

    @MainActor
    private func renderShareUIImage() -> UIImage? {
        let renderer = ImageRenderer(
            content: PosterCanvasView(poster: currentPoster)
                .frame(width: 360, height: 640)
        )
        renderer.scale = 3.0
        return renderer.uiImage
    }
}
