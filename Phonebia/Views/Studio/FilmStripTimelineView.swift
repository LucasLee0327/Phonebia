import SwiftUI

public struct FilmStripTimelineView: View {
    public enum TimelineScale: String, CaseIterable, Identifiable {
        case today = "今日底片"
        case year = "本年 52 週"
        case life = "人生 4000 週"

        public var id: String { rawValue }
    }

    @State private var store = PhonebiaStore.shared
    @State private var scale: TimelineScale = .today
    @State private var selectedBirthYear: Int = 2002
    @State private var editingBirthYear: Bool = false

    public let now: Date

    public init(now: Date = Date()) {
        self.now = now
    }

    public var body: some View {
        CelluloidCard {
            VStack(alignment: .leading, spacing: 12) {
                ReelSectionHeader(
                    "35MM",
                    title: "膠捲時間軸",
                    trailing: scaleTrailingText
                )

                Picker("時間尺度", selection: $scale) {
                    ForEach(TimelineScale.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                VStack(spacing: 6) {
                    SprocketRailView()

                    switch scale {
                    case .today:
                        todayStripContent
                    case .year:
                        yearStripContent
                    case .life:
                        lifeStripContent
                    }

                    SprocketRailView()
                }
                .padding(8)
                .background(CinemaTheme.cinemaObsidian)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(CinemaTheme.kodakGold.opacity(0.22), lineWidth: 1)
                )
            }
        }
        .onAppear {
            if let savedYear = store.state.cinemaProfile.userBirthYear {
                selectedBirthYear = savedYear
            }
        }
    }

    private var scaleTrailingText: String {
        switch scale {
        case .today:
            let hour = Calendar.current.component(.hour, from: now)
            return String(format: "%02d:00 FRAME", hour)
        case .year:
            let week = FilmStripCalculator.currentWeekOfYear(now: now)
            return "WEEK \(week)/52"
        case .life:
            if let year = store.state.cinemaProfile.userBirthYear {
                let lived = FilmStripCalculator.livedWeeks(birthYear: year, now: now)
                return "\(lived) / \(FilmStripCalculator.totalLifeWeeks)w"
            }
            return "SETUP"
        }
    }

    private var todayStripContent: some View {
        let cal = Calendar.current
        let currentHour = cal.component(.hour, from: now)
        let focusBuckets = FilmStripCalculator.hourlyFocusMinutes(in: store.state, on: now, calendar: cal)
        let breachHours = Set(
            store.state.breachHistory
                .filter { cal.isDate($0.triggeredAt, inSameDayAs: now) && $0.outcome == .escalatedToEmergency }
                .map { cal.component(.hour, from: $0.triggeredAt) }
        )

        return VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 12), spacing: 6) {
                ForEach(0..<24, id: \.self) { hour in
                    let isCurrent = hour == currentHour
                    let isPast = hour < currentHour
                    let hasFocus = focusBuckets[hour] > 0
                    let hasScar = breachHours.contains(hour)

                    VStack(spacing: 3) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(frameFill(hasFocus: hasFocus, isPast: isPast, isCurrent: isCurrent))
                                .frame(height: 24)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .strokeBorder(
                                            isCurrent ? CinemaTheme.ivoryInk : CinemaTheme.kodakGold.opacity(0.18),
                                            lineWidth: isCurrent ? 1.5 : 0.7
                                        )
                                )

                            if hasScar {
                                Circle()
                                    .fill(CinemaTheme.safelightRed)
                                    .frame(width: 6, height: 6)
                            }
                        }

                        Text(String(format: "%02d", hour))
                            .font(CinemaTheme.mono(8))
                            .foregroundStyle(isCurrent ? CinemaTheme.ivoryInk : CinemaTheme.silverHalideSecondary)
                    }
                }
            }

            HStack(spacing: 12) {
                legendDot(color: CinemaTheme.kodakGold, label: "開拍專注")
                legendDot(color: CinemaTheme.kodakGold.opacity(0.32), label: "已度過")
                legendDot(color: CinemaTheme.safelightRed, label: "破戒燒痕")
            }
            .padding(.top, 2)
        }
    }

    private func frameFill(hasFocus: Bool, isPast: Bool, isCurrent: Bool) -> Color {
        if hasFocus { return CinemaTheme.kodakGold }
        if isCurrent { return CinemaTheme.elevatedReel }
        if isPast { return CinemaTheme.kodakGold.opacity(0.32) }
        return CinemaTheme.celluloidSurface
    }

    private var yearStripContent: some View {
        let currentWeek = FilmStripCalculator.currentWeekOfYear(now: now)
        return VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 13), spacing: 4) {
                ForEach(1...52, id: \.self) { week in
                    let isCurrent = week == currentWeek
                    let isElapsed = week < currentWeek
                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                        .fill(
                            isElapsed
                                ? CinemaTheme.kodakGold.opacity(0.85)
                                : (isCurrent ? CinemaTheme.ivoryInk.opacity(0.25) : CinemaTheme.elevatedReel)
                        )
                        .frame(height: 14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                .strokeBorder(isCurrent ? CinemaTheme.ivoryInk : Color.clear, lineWidth: 1.4)
                        )
                }
            }

            Text("今年第 \(currentWeek) 週 · 剩餘 \(max(0, 52 - currentWeek)) 週底片待拍攝")
                .font(CinemaTheme.mono(10))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
        }
    }

    @ViewBuilder
    private var lifeStripContent: some View {
        if let birthYear = store.state.cinemaProfile.userBirthYear, !editingBirthYear {
            let lived = FilmStripCalculator.livedWeeks(birthYear: birthYear, now: now)
            let remaining = max(0, FilmStripCalculator.totalLifeWeeks - lived)

            VStack(alignment: .leading, spacing: 8) {
                Canvas { context, size in
                    let cols = 50
                    let rows = 80
                    let gap: CGFloat = 1.2
                    let cellW = (size.width - CGFloat(cols - 1) * gap) / CGFloat(cols)
                    let cellH = (size.height - CGFloat(rows - 1) * gap) / CGFloat(rows)

                    for idx in 0..<FilmStripCalculator.totalLifeWeeks {
                        let row = idx / cols
                        let col = idx % cols
                        let x = CGFloat(col) * (cellW + gap)
                        let y = CGFloat(row) * (cellH + gap)
                        let rect = CGRect(x: x, y: y, width: max(1, cellW), height: max(1, cellH))

                        let color: Color
                        if idx < lived {
                            color = CinemaTheme.kodakGold.opacity(0.82)
                        } else if idx == lived {
                            color = CinemaTheme.ivoryInk
                        } else {
                            color = CinemaTheme.elevatedReel
                        }
                        context.fill(Path(rect), with: .color(color))
                    }
                }
                .frame(height: 185)

                HStack {
                    Text("已曝光 \(lived) / \(FilmStripCalculator.totalLifeWeeks) 週 · 剩餘 \(remaining) 週")
                        .font(CinemaTheme.mono(10, weight: .semibold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                    Spacer()
                    Button("修改出生年") {
                        selectedBirthYear = birthYear
                        editingBirthYear = true
                    }
                    .font(CinemaTheme.mono(10, weight: .bold))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                }
            }
        } else {
            VStack(spacing: 10) {
                Text("設定出生年份，沖洗專屬你的 4000 週人生膠捲")
                    .font(CinemaTheme.serif(15, weight: .bold))
                    .foregroundStyle(CinemaTheme.ivoryInk)
                    .multilineTextAlignment(.center)

                Picker("出生年份", selection: $selectedBirthYear) {
                    ForEach(1955...2018, id: \.self) { year in
                        Text("\(String(year)) 年").tag(year)
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: 110)

                HStack(spacing: 10) {
                    if store.state.cinemaProfile.userBirthYear != nil {
                        Button("取消") {
                            editingBirthYear = false
                        }
                        .font(CinemaTheme.mono(12, weight: .semibold))
                        .foregroundStyle(CinemaTheme.silverHalideSecondary)
                    }

                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        store.updateUserBirthYear(selectedBirthYear)
                        editingBirthYear = false
                    } label: {
                        Text("確認建立人生膠捲")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CinemaActionButtonStyle())
                }
            }
            .padding(.vertical, 6)
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(CinemaTheme.mono(9))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
        }
    }
}
