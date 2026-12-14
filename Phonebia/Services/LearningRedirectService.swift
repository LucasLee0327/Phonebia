import Foundation
import UIKit

public enum RedirectClaimOutcome: Equatable, Sendable {
    case none
    case tooShort(elapsedSeconds: Int, requiredSeconds: Int)
    case grantedDoubleBonus(targetName: String, elapsedSeconds: Int, redeemedL3NG: Bool)
    case dailyBonusLimitReached(targetName: String, elapsedSeconds: Int, redeemedL3NG: Bool)
}

@MainActor
public final class LearningRedirectService {
    public static let shared = LearningRedirectService()
    public static let requiredStaySeconds = 180
    public static let maxDailyDoubleBonuses = 3

    private init() {}

    public func beginRedirect(
        to target: LearningRedirectTarget,
        fromL3Breach: Bool,
        store: PhonebiaStore = .shared,
        now: Date = Date(),
        openURLAction: ((URL) -> Void)? = nil
    ) {
        AlarmCoordinator.shared.dismissActiveBreach(outcome: .redirectedToStudy)

        let claim = RedirectPendingClaim(
            targetName: target.name,
            urlScheme: target.urlScheme,
            leftAt: now,
            fromL3Breach: fromL3Breach
        )
        store.setPendingRedirectClaim(claim)

        if let url = URL(string: target.urlScheme) {
            if let openURLAction {
                openURLAction(url)
            } else {
                UIApplication.shared.open(url)
            }
        }
    }

    @discardableResult
    public func evaluateReturnOnActive(
        store: PhonebiaStore = .shared,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> RedirectClaimOutcome {
        guard let claim = store.state.pendingRedirectClaim else {
            return .none
        }
        store.setPendingRedirectClaim(nil)

        let elapsed = max(0, Int(now.timeIntervalSince(claim.leftAt)))
        guard elapsed >= Self.requiredStaySeconds else {
            store.statusBannerMessage = "停留學習 App \(elapsed) 秒（滿 \(Self.requiredStaySeconds) 秒可獲雙倍充能與 NG 贖回）"
            return .tooShort(elapsedSeconds: elapsed, requiredSeconds: Self.requiredStaySeconds)
        }

        let redeemedL3NG = claim.fromL3Breach || store.state.isTonightPosterSeizedNG
        if redeemedL3NG {
            store.redeemTonightPosterNG()
        }

        let granted = store.recordDoubleBonusGrant(at: now, calendar: calendar)
        if granted {
            store.statusBannerMessage = "太棒了！在 \(claim.targetName) 專注 \(max(1, elapsed / 60)) 分鐘，已核發雙倍充能！"
            return .grantedDoubleBonus(
                targetName: claim.targetName,
                elapsedSeconds: elapsed,
                redeemedL3NG: redeemedL3NG
            )
        } else {
            store.statusBannerMessage = "已完成 \(claim.targetName) 學習停留（今日 \(Self.maxDailyDoubleBonuses) 次雙倍充能額度已滿）"
            return .dailyBonusLimitReached(
                targetName: claim.targetName,
                elapsedSeconds: elapsed,
                redeemedL3NG: redeemedL3NG
            )
        }
    }
}
