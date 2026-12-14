#if canImport(ActivityKit)
import ActivityKit
import SwiftUI
import WidgetKit

struct FilmingLiveActivity: Widget {
    private let obsidian = Color(red: 0.043, green: 0.043, blue: 0.039)
    private let ivory = Color(red: 0.949, green: 0.925, blue: 0.882)
    private let silver = Color(red: 0.608, green: 0.584, blue: 0.549)
    private let brass = Color(red: 0.851, green: 0.655, blue: 0.290)
    private let safelight = Color(red: 0.878, green: 0.271, blue: 0.220)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FilmingActivityAttributes.self) { context in
            lockScreenBanner(context: context)
                .activityBackgroundTint(obsidian)
                .activitySystemActionForegroundColor(ivory)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(safelight)
                            .frame(width: 7, height: 7)
                        Text(context.state.statusTag)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(safelight)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.attributes.startedAt...context.attributes.targetEndAt, countsDown: true)
                        .font(.system(size: 22, weight: .semibold))
                        .width(.compressed)
                        .monospacedDigit()
                        .foregroundStyle(brass)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ivory)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        ProgressView(
                            timerInterval: context.attributes.startedAt...context.attributes.targetEndAt,
                            countsDown: false
                        )
                        .tint(brass)

                        HStack {
                            Text("已鎖定 \(context.state.lockedAppCount) 個受控 App")
                                .font(.system(size: 10))
                                .foregroundStyle(silver)
                            Spacer()
                            Text("35MM FILMING")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(brass)
                        }
                    }
                    .padding(.top, 2)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Circle()
                        .fill(safelight)
                        .frame(width: 6, height: 6)
                    Image(systemName: "camera.aperture")
                        .font(.caption2)
                        .foregroundStyle(brass)
                }
            } compactTrailing: {
                Text(timerInterval: context.attributes.startedAt...context.attributes.targetEndAt, countsDown: true)
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(brass)
                    .frame(minWidth: 40)
            } minimal: {
                Image(systemName: "camera.aperture")
                    .font(.caption2)
                    .foregroundStyle(safelight)
            }
            .widgetURL(URL(string: "phonebia://studio"))
            .keylineTint(brass)
        }
    }

    private func lockScreenBanner(context: ActivityViewContext<FilmingActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(safelight)
                        .frame(width: 7, height: 7)
                    Text(context.state.statusTag)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(safelight)
                }
                Spacer()
                Text("LOCKED · \(context.state.lockedAppCount) APPS")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(silver)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(context.attributes.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ivory)
                    .lineLimit(1)
                Spacer()
                Text(timerInterval: context.attributes.startedAt...context.attributes.targetEndAt, countsDown: true)
                    .font(.system(size: 28, weight: .light))
                    .width(.compressed)
                    .monospacedDigit()
                    .foregroundStyle(brass)
            }

            ProgressView(
                timerInterval: context.attributes.startedAt...context.attributes.targetEndAt,
                countsDown: false
            )
            .tint(brass)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}
#endif
