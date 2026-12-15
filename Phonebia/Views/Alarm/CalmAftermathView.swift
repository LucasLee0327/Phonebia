import SwiftUI

public struct CalmAftermathView: View {
    public let summary: BreachAftermath

    @State private var coordinator = AlarmCoordinator.shared
    @State private var router = AppRouter.shared

    public init(summary: BreachAftermath) {
        self.summary = summary
    }

    public var body: some View {
        ZStack {
            CinemaTheme.cinemaObsidian.ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                ZStack {
                    Circle()
                        .fill(CinemaTheme.kodakGold.opacity(0.14))
                        .frame(width: 96, height: 96)
                    Circle()
                        .strokeBorder(CinemaTheme.kodakGold.opacity(0.45), lineWidth: 1.0)
                        .frame(width: 96, height: 96)
                    Image(systemName: "film.stack")
                        .font(.system(size: 38, weight: .medium))
                        .foregroundStyle(CinemaTheme.kodakGold)
                }

                VStack(spacing: 10) {
                    Text("TAKE SAVED · 膠捲未燒毀")
                        .font(CinemaTheme.eyebrow(11, weight: .bold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                        .tracking(1.6)

                    Text("第 \(summary.todayBlockedCount) 次守住今天的主導權")
                        .font(CinemaTheme.editorialSerif(24, weight: .bold))
                        .foregroundStyle(CinemaTheme.ivoryInk)
                        .multilineTextAlignment(.center)

                    Text("已成功避開「\(summary.app.name)」（耗時 \(summary.exposureSeconds) 秒）。")
                        .font(CinemaTheme.body(14))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        .multilineTextAlignment(.center)

                    Text("+1 次擊退記錄已計入今晚暗房曝光加權")
                        .font(CinemaTheme.body(12, weight: .semibold))
                        .foregroundStyle(CinemaTheme.patinaGreen)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(CinemaTheme.patinaGreen.opacity(0.14))
                        .clipShape(Capsule())
                }

                Spacer()

                Button {
                    HapticAlarmEngine.shared.playSuccessPulse()
                    coordinator.clearAftermath()
                } label: {
                    Text("收起畫面，回到原本片場")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CinemaActionButtonStyle())

                Button {
                    let appID = summary.app.id
                    coordinator.clearAftermath()
                    router.routeToEmergencyPassFromBreach(forAppID: appID)
                } label: {
                    Text("若確實有急事，轉入嚴格審核通道（強制 ≥30 秒等待）")
                        .font(CinemaTheme.body(12, weight: .medium))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                        .underline()
                }
                .padding(.bottom, 12)
            }
            .padding(24)
        }
        .preferredColorScheme(.dark)
    }
}
