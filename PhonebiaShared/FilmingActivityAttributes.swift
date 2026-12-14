#if canImport(ActivityKit)
import ActivityKit
import Foundation

public struct FilmingActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public var lockedAppCount: Int
        public var isRedAlert: Bool
        public var statusTag: String

        public init(
            lockedAppCount: Int,
            isRedAlert: Bool = false,
            statusTag: String = "REC · 24 FPS"
        ) {
            self.lockedAppCount = lockedAppCount
            self.isRedAlert = isRedAlert
            self.statusTag = statusTag
        }
    }

    public var sessionID: UUID
    public var title: String
    public var startedAt: Date
    public var targetEndAt: Date
    public var durationMinutes: Int

    public init(
        sessionID: UUID,
        title: String,
        startedAt: Date,
        targetEndAt: Date,
        durationMinutes: Int
    ) {
        self.sessionID = sessionID
        self.title = title
        self.startedAt = startedAt
        self.targetEndAt = targetEndAt
        self.durationMinutes = durationMinutes
    }
}
#endif
