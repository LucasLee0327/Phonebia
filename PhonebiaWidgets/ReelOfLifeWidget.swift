import SwiftUI
import WidgetKit

struct ReelWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSharedSnapshot
}

struct ReelWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> ReelWidgetEntry {
        ReelWidgetEntry(
            date: Date(),
            snapshot: WidgetSharedSnapshot(
                todayFocusMinutes: 45,
                todayFocusSessions: 2,
                todayBlockedCount: 3,
                todaySoberPercent: 98,
                enabledAppCount: 2,
                hasShortcutSetup: true,
                hourlyFocusMinutes: [0,0,0,0,0,0,0,0,0,25,20,0,0,0,0,0,0,0,0,0,0,0,0,0]
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (ReelWidgetEntry) -> Void) {
        let snap = context.isPreview ? placeholder(in: context).snapshot : WidgetSharedSnapshot.load()
        completion(ReelWidgetEntry(date: Date(), snapshot: snap))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ReelWidgetEntry>) -> Void) {
        let now = Date()
        let snap = WidgetSharedSnapshot.load()
        let entry = ReelWidgetEntry(date: now, snapshot: snap)

        let nextRefresh: Date
        if let end = snap.activeFilmingEnd, end > now {
            nextRefresh = end.addingTimeInterval(2)
        } else {
            nextRefresh = now.addingTimeInterval(15 * 60)
        }
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

struct ReelOfLifeWidget: Widget {
    static let kind = "com.phonebia.app.widgets.reel"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: ReelWidgetProvider()) { entry in
            ReelOfLifeWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color(red: 0.043, green: 0.043, blue: 0.039)
                }
        }
        .configurationDisplayName("今日片場 · Reel of Life")
        .description("顯示開拍專注倒數、今日清醒佔比與 35mm 曝光進度。")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryRectangular,
            .accessoryCircular
        ])
    }
}

private struct ReelOfLifeWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ReelWidgetEntry

    private let obsidian = Color(red: 0.043, green: 0.043, blue: 0.039)
    private let surface = Color(red: 0.095, green: 0.090, blue: 0.082)
    private let ivory = Color(red: 0.949, green: 0.925, blue: 0.882)
    private let silver = Color(red: 0.608, green: 0.584, blue: 0.549)
    private let brass = Color(red: 0.851, green: 0.655, blue: 0.290)
    private let safelight = Color(red: 0.878, green: 0.271, blue: 0.220)

    private var snap: WidgetSharedSnapshot { entry.snapshot }
    private var isFilming: Bool { snap.isFilmingActive(at: entry.date) }

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
                .widgetURL(URL(string: isFilming ? "phonebia://studio" : "phonebia://action?minutes=25"))
        case .systemMedium:
            mediumView
                .widgetURL(URL(string: "phonebia://studio"))
        case .accessoryRectangular:
            accessoryRectangularView
                .widgetURL(URL(string: "phonebia://studio"))
        case .accessoryCircular:
            accessoryCircularView
                .widgetURL(URL(string: isFilming ? "phonebia://studio" : "phonebia://action?minutes=25"))
        default:
            smallView
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Circle()
                    .fill(isFilming ? safelight : brass)
                    .frame(width: 6, height: 6)
                Text(isFilming ? "REC · 24 FPS" : "35MM STANDBY")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(isFilming ? safelight : silver)
                Spacer()
            }

            Spacer()

            if isFilming,
               let start = snap.activeFilmingStart,
               let end = snap.activeFilmingEnd {
                Text(snap.activeFilmingTitle ?? "專注拍攝中")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ivory)
                    .lineLimit(1)
                Text(timerInterval: start...end, countsDown: true)
                    .font(.system(size: 32, weight: .light))
                    .width(.compressed)
                    .monospacedDigit()
                    .foregroundStyle(brass)
            } else {
                Text("\(snap.todayFocusMinutes)m")
                    .font(.system(size: 36, weight: .light))
                    .width(.compressed)
                    .monospacedDigit()
                    .foregroundStyle(ivory)
                Text("今日曝光 · 清醒 \(snap.todaySoberPercent)%")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(silver)
            }

            Spacer()

            HStack {
                Text(isFilming ? "LOCKED · \(snap.enabledAppCount)" : "ACTION 25m ▸")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(brass)
                Spacer()
            }
        }
        .padding(2)
    }

    private var mediumView: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(isFilming ? safelight : brass)
                        .frame(width: 6, height: 6)
                    Text(isFilming ? "REC · 24 FPS" : "REEL OF LIFE")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(isFilming ? safelight : silver)
                }

                Spacer()

                if isFilming,
                   let start = snap.activeFilmingStart,
                   let end = snap.activeFilmingEnd {
                    Text(snap.activeFilmingTitle ?? "專注鏡頭")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ivory)
                        .lineLimit(1)
                    Text(timerInterval: start...end, countsDown: true)
                        .font(.system(size: 38, weight: .light))
                        .width(.compressed)
                        .monospacedDigit()
                        .foregroundStyle(brass)
                } else {
                    Text("\(snap.todayFocusMinutes)m")
                        .font(.system(size: 40, weight: .light))
                        .width(.compressed)
                        .monospacedDigit()
                        .foregroundStyle(ivory)
                    Text("\(snap.todayFocusSessions) 場殺青 · 擊退 \(snap.todayBlockedCount) 次")
                        .font(.system(size: 11))
                        .foregroundStyle(silver)
                }

                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 6) {
                Text("24H EXPOSURE")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(silver)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 8), spacing: 3) {
                    ForEach(0..<24, id: \.self) { hour in
                        let mins = hour < snap.hourlyFocusMinutes.count ? snap.hourlyFocusMinutes[hour] : 0
                        RoundedRectangle(cornerRadius: 2)
                            .fill(mins > 0 ? brass : surface)
                            .frame(height: 16)
                    }
                }

                Spacer()

                Text("SOBER \(snap.todaySoberPercent)%")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(brass)
            }
            .frame(width: 145)
        }
        .padding(2)
    }

    private var accessoryRectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "camera.aperture")
                    .font(.caption2)
                Text(isFilming ? "REC · 拍攝中" : "PHONEBIA · 35MM")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
            }
            if isFilming,
               let start = snap.activeFilmingStart,
               let end = snap.activeFilmingEnd {
                Text(timerInterval: start...end, countsDown: true)
                    .font(.system(size: 20, weight: .bold))
                    .monospacedDigit()
            } else {
                Text("今日 \(snap.todayFocusMinutes)m · 清醒 \(snap.todaySoberPercent)%")
                    .font(.system(size: 13, weight: .semibold))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var accessoryCircularView: some View {
        ZStack {
            AccessoryWidgetBackground()
            if isFilming,
               let start = snap.activeFilmingStart,
               let end = snap.activeFilmingEnd {
                VStack(spacing: 1) {
                    Text("REC")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                    Text(timerInterval: start...end, countsDown: true)
                        .font(.system(size: 12, weight: .bold))
                        .monospacedDigit()
                        .minimumScaleFactor(0.7)
                }
            } else {
                VStack(spacing: 1) {
                    Image(systemName: "camera.aperture")
                        .font(.caption2)
                    Text("\(snap.todayFocusMinutes)m")
                        .font(.system(size: 11, weight: .bold))
                        .monospacedDigit()
                }
            }
        }
    }
}
