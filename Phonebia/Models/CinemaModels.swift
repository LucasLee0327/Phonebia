import Foundation

public struct FocusTimerSession: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var startedAt: Date
    public var targetEndAt: Date
    public var durationMinutes: Int
    public var isActive: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        startedAt: Date = Date(),
        targetEndAt: Date,
        durationMinutes: Int,
        isActive: Bool = true
    ) {
        self.id = id
        self.title = title
        self.startedAt = startedAt
        self.targetEndAt = targetEndAt
        self.durationMinutes = max(1, durationMinutes)
        self.isActive = isActive
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.title = try container.decodeIfPresent(String.self, forKey: .title) ?? "無題場次"
        self.startedAt = try container.decode(Date.self, forKey: .startedAt)
        self.targetEndAt = try container.decode(Date.self, forKey: .targetEndAt)
        self.durationMinutes = max(1, try container.decodeIfPresent(Int.self, forKey: .durationMinutes) ?? 25)
        self.isActive = try container.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
    }

    public func remainingSeconds(at date: Date = Date()) -> Int {
        max(0, Int(ceil(targetEndAt.timeIntervalSince(date))))
    }

    public func elapsedSeconds(at date: Date = Date()) -> Int {
        let total = max(0, Int(targetEndAt.timeIntervalSince(startedAt)))
        return max(0, min(total, Int(date.timeIntervalSince(startedAt))))
    }

    public func progress(at date: Date = Date()) -> Double {
        let total = max(1.0, targetEndAt.timeIntervalSince(startedAt))
        let elapsed = max(0.0, min(total, date.timeIntervalSince(startedAt)))
        return elapsed / total
    }

    public func isExpired(at date: Date = Date()) -> Bool {
        targetEndAt <= date
    }
}

public struct CompletedFocusReel: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var startedAt: Date
    public var endedAt: Date
    public var durationMinutes: Int
    public var completedNormally: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        startedAt: Date,
        endedAt: Date,
        durationMinutes: Int,
        completedNormally: Bool = true
    ) {
        self.id = id
        self.title = title
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.durationMinutes = max(1, durationMinutes)
        self.completedNormally = completedNormally
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.title = try container.decodeIfPresent(String.self, forKey: .title) ?? "無題場次"
        self.startedAt = try container.decode(Date.self, forKey: .startedAt)
        self.endedAt = try container.decodeIfPresent(Date.self, forKey: .endedAt) ?? Date()
        self.durationMinutes = max(1, try container.decodeIfPresent(Int.self, forKey: .durationMinutes) ?? 25)
        self.completedNormally = try container.decodeIfPresent(Bool.self, forKey: .completedNormally) ?? true
    }
}

public struct CinemaProfileState: Codable, Hashable, Sendable {
    public var userBirthYear: Int?
    public var defaultFilmingMinutes: Int

    public init(
        userBirthYear: Int? = nil,
        defaultFilmingMinutes: Int = 25
    ) {
        self.userBirthYear = userBirthYear
        self.defaultFilmingMinutes = max(5, min(180, defaultFilmingMinutes))
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.userBirthYear = try container.decodeIfPresent(Int.self, forKey: .userBirthYear)
        let rawMinutes = try container.decodeIfPresent(Int.self, forKey: .defaultFilmingMinutes) ?? 25
        self.defaultFilmingMinutes = max(5, min(180, rawMinutes))
    }
}

public enum FilmStripCalculator {
    public static let totalLifeWeeks = 4000

    public static func livedWeeks(
        birthYear: Int,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        var comps = DateComponents()
        comps.year = birthYear
        comps.month = 1
        comps.day = 1
        guard let start = calendar.date(from: comps) else { return 0 }
        let days = max(0, calendar.dateComponents([.day], from: start, to: now).day ?? 0)
        return max(0, min(totalLifeWeeks, days / 7))
    }

    public static func currentWeekOfYear(
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        max(1, min(52, calendar.component(.weekOfYear, from: now)))
    }

    public static func hourlyFocusMinutes(
        in state: PhonebiaState,
        on date: Date = Date(),
        calendar: Calendar = .current
    ) -> [Int] {
        var buckets = Array(repeating: 0, count: 24)
        for reel in state.completedFocusReels where calendar.isDate(reel.startedAt, inSameDayAs: date) {
            let hour = calendar.component(.hour, from: reel.startedAt)
            if (0..<24).contains(hour) {
                buckets[hour] += reel.durationMinutes
            }
        }
        if let active = state.activeFocusSession, calendar.isDate(active.startedAt, inSameDayAs: date) {
            let hour = calendar.component(.hour, from: active.startedAt)
            let elapsedMins = active.elapsedSeconds(at: date) / 60
            if (0..<24).contains(hour) && elapsedMins > 0 {
                buckets[hour] += elapsedMins
            }
        }
        return buckets
    }
}
