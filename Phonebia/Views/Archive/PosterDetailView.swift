import CoreMotion
import SwiftUI
import UIKit

public struct PosterDetailView: View {
    @Environment(\.dismiss) private var dismiss
    public let poster: CinemaPoster

    @State private var tiltX: Double = 0
    @State private var tiltY: Double = 0
    @State private var isHidingTypography: Bool = false
    @State private var motionManager: CMMotionManager?
    @State private var cachedShareImage: UIImage?

    public init(poster: CinemaPoster) {
        self.poster = poster
    }

    private var rarityColor: Color {
        CinemaTheme.color(fromHex: poster.rarity.accentHex)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(spacing: 8) {
                        PosterCanvasView(
                            poster: poster,
                            mode: .detailPreview,
                            tiltX: tiltX,
                            tiltY: tiltY,
                            hideTypography: isHidingTypography
                        )
                        .frame(maxWidth: 320)
                        .frame(maxWidth: .infinity)
                        .shadow(color: Color.black.opacity(0.65), radius: 22, y: 12)
                        .onLongPressGesture(minimumDuration: 0.25, pressing: { pressing in
                            withAnimation(.easeInOut(duration: 0.16)) {
                                isHidingTypography = pressing
                            }
                        }, perform: {})

                        Text(poster.rarity.tierRank >= 3
                             ? "長按海報可欣賞純攝影原圖 · 傾斜手機可檢視金屬箔反光"
                             : "長按海報可暫時隱藏文字，欣賞純攝影原圖")
                            .font(CinemaTheme.body(11))
                            .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    }

                    // Print Origin Certificate
                    CelluloidCard(borderColor: rarityColor.opacity(0.35)) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Text(poster.rarity.editionCode)
                                    .font(CinemaTheme.eyebrow(10, weight: .bold))
                                    .foregroundStyle(CinemaTheme.cinemaObsidian)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(rarityColor)
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                Text(poster.rarity.displayName)
                                    .font(CinemaTheme.body(15, weight: .semibold))
                                    .foregroundStyle(CinemaTheme.ivoryInk)
                                Spacer()
                                if let serial = poster.editionSerial {
                                    Text(serial)
                                        .font(CinemaTheme.eyebrow(10, weight: .bold))
                                        .foregroundStyle(rarityColor)
                                }
                            }

                            Text(poster.rarity.criteriaDescription)
                                .font(CinemaTheme.body(12))
                                .foregroundStyle(CinemaTheme.silverHalideSecondary)

                            EditorialRule()

                            VStack(alignment: .leading, spacing: 5) {
                                originRow(label: "主題盲盒池", value: poster.resolvedThemeDefinition.displayName)
                                originRow(label: "暗房版式", value: poster.layoutTemplate.canonicalLayout.displayName)
                                originRow(
                                    label: "誕生紀錄",
                                    value: poster.drawOriginSummary ?? "有效片場 \(poster.focusMinutes)m · 擊退 \(poster.blockedCount) 次"
                                )
                            }
                        }
                    }

                    if poster.isSeizedNG {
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

                    if !poster.isSeizedNG, let rendered = cachedShareImage {
                        ShareLink(
                            item: Image(uiImage: rendered),
                            preview: SharePreview(poster.title, image: Image(uiImage: rendered))
                        ) {
                            Label("匯出 9:16 直角滿版海報至相簿 / 分享", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(CinemaActionButtonStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(CinemaTheme.cinemaObsidian.ignoresSafeArea())
            .navigationTitle("暗房孤本鑑賞室")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                        .foregroundStyle(CinemaTheme.ivoryInk)
                }
            }
            .onAppear {
                if !poster.isSeizedNG && cachedShareImage == nil {
                    cachedShareImage = renderShareUIImage()
                }
                startGyroIfPrestige()
            }
            .onDisappear {
                motionManager?.stopDeviceMotionUpdates()
                motionManager = nil
            }
        }
    }

    private func originRow(label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(CinemaTheme.body(11))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
                .frame(width: 72, alignment: .leading)
            Text(value)
                .font(CinemaTheme.body(12, weight: .medium))
                .foregroundStyle(CinemaTheme.ivoryInk)
            Spacer(minLength: 0)
        }
    }

    private func startGyroIfPrestige() {
        guard poster.rarity.tierRank >= 3 else { return }
        let manager = CMMotionManager()
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 24.0
        manager.startDeviceMotionUpdates(to: .main) { motion, _ in
            guard let motion else { return }
            tiltX = max(-1.0, min(1.0, motion.attitude.roll))
            tiltY = max(-1.0, min(1.0, motion.attitude.pitch))
        }
        motionManager = manager
    }

    @MainActor
    private func renderShareUIImage() -> UIImage? {
        let renderer = ImageRenderer(
            content: PosterCanvasView(poster: poster, mode: .fullBleedExport)
                .frame(width: 360, height: 640)
        )
        renderer.scale = 3.0
        return renderer.uiImage
    }
}
