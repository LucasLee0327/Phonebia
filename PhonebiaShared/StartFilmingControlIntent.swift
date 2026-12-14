import AppIntents
import Foundation

@available(iOS 18.0, *)
public struct StartFilmingControlIntent: AppIntent {
    public static var title: LocalizedStringResource = "開拍 25 分鐘鏡頭"
    public static var description = IntentDescription(
        "立即鎖定受控 App，啟動 25 分鐘 35mm 專注開拍與動態島倒數。"
    )
    public static var openAppWhenRun: Bool = true

    public init() {}

    public func perform() async throws -> some IntentResult {
        PendingControlCommand.write(PendingControlCommand(action: "startFilming", durationMinutes: 25))
        return .result()
    }
}
