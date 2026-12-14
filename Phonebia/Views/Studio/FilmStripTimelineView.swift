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
        VStack(alignment: .leading, spacing: 14) {
            EditorialSectionHeader(
                "35MM FILM ROLL",
                title: "膠捲時間軸",
                trailing: scaleTrailingText
            )

            EditorialUnderlineTabs(
                items: TimelineScale.allCases,
                selection: $scale,
                accentColor: CinemaTheme.kodakGold
            )

            VStack(spacing: 6) {
                SprocketRailView()

                switch scale {
                case .today:
                    todayContactSheetStrip
                case .year:
                    yearStripContent
                case .life:
                    lifeStripContent
                }

                SprocketRailView()
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
            .background(CinemaTheme.celluloidSurface)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(CinemaTheme.hairline, lineWidth: 0.6)
            )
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

    // Continuous scrollable 35mm film contact sheet with edge rebate codes
    private var todayContactSheetStrip: some View {
        let cal = Calendar.current
        let currentHour = cal.component(.hour, from: now)
        let focusBuckets = FilmStripCalculator.hourlyFocusMinutes(in: store.state, on: now, calendar: cal)
        let breachHours = Set(
            store.state.breachHistory
                .filter { cal.isDate($0.triggeredAt, inSameDayAs: now) && $0.outcome == .escalatedToEmergency }
                .map { cal.component(.hour, from: $0.triggeredAt) }
        )

        return VStack(alignment: .leading, spacing: 8) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 6) {
                        ForEach(0..<24, id: \.self) { hour in
                            let isCurrent = hour == currentHour
                            let isPast = hour < currentHour
                            let focusMins = focusBuckets[hour]
                            let hasFocus = focusMins > 0
                            let hasScar = breachHours.contains(hour)

                            VStack(spacing: 3) {
                                Text(String(format: "%02dA", hour))
                                    .font(CinemaTheme.eyebrow(8, weight: .semibold))
                                    .foregroundStyle(isCurrent ? CinemaTheme.kodakGold : CinemaTheme.silverHalideSecondary.opacity(0.65))

                                ZStack {
                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                        .fill(frameFill(hasFocus: hasFocus, isPast: isPast, isCurrent: isCurrent))
                                        .frame(width: 44, height: 34)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                .strokeBorder(
                                                    isCurrent ? CinemaTheme.ivoryInk : CinemaTheme.hairline,
                                                    lineWidth: isCurrent ? 1.4 : 0.6
                                                )
                                        )

                                    if hasFocus {
                                        Text("\(focusMins)m")
                                            .font(CinemaTheme.numeric(10, weight: .bold))
                                            .foregroundStyle(CinemaTheme.cinemaObsidian)
                                    } else if isCurrent {
                                        Circle()
                                            .fill(CinemaTheme.ivoryInk)
                                            .frame(width: 4, height: 4)
                                    }

                                    if hasScar {
                                        Circle()
                                            .fill(CinemaTheme.safelightRed)
                                            .frame(width: 6, height: 6)
                                            .offset(x: 14, y: -10)
                                    }
                                }

                                Text(String(format: "%02d:00", hour))
                                    .font(CinemaTheme.eyebrow(8, weight: .regular))
                                    .foregroundStyle(isCurrent ? CinemaTheme.ivoryInk : CinemaTheme.silverHalideSecondary)
                            }
                            .id(hour)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                }
                .onAppear {
                    proxy.scrollTo(max(0, currentHour - 2), anchor: .leading)
                }
            }

            HStack(spacing: 14) {
                legendDot(color: CinemaTheme.kodakGold, label: "曝光專注")
                legendDot(color: Color(red: 0.25, green: 0.21, blue: 0.16), label: "已流逝")
                legendDot(color: CinemaTheme.safelightRed, label: "破戒燒痕")
                Spacer()
                Text("PHONEBIA 400 · DX")
                    .font(CinemaTheme.eyebrow(8, weight: .medium))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary.opacity(0.7))
            }
            .padding(.horizontal, 4)
            .padding(.top, 2)
        }
    }

    private func frameFill(hasFocus: Bool, isPast: Bool, isCurrent: Bool) -> Color {
        if hasFocus { return CinemaTheme.kodakGold }
        if isCurrent { return CinemaTheme.elevatedReel }
        if isPast { return Color(red: 0.21, green: 0.17, blue: 0.13) }
        return CinemaTheme.cinemaObsidian
    }

    private var yearStripContent: some View {
        let currentWeek = FilmStripCalculator.currentWeekOfYear(now: now)
        return VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 13), spacing: 4) {
                ForEach(1...52, id: \.self) { week in
                    let isCurrent = week == currentWeek
                    let isElapsed = week < currentWeek
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(
                            isElapsed
                                ? CinemaTheme.kodakGold.opacity(0.80)
                                : (isCurrent ? CinemaTheme.ivoryInk.opacity(0.28) : CinemaTheme.elevatedReel)
                        )
                        .frame(height: 14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .strokeBorder(isCurrent ? CinemaTheme.ivoryInk : Color.clear, lineWidth: 1.2)
                        )
                }
            }

            Text("今年第 \(currentWeek) 週 · 剩餘 \(max(0, 52 - currentWeek)) 週底片待拍攝")
                .font(CinemaTheme.body(11, weight: .regular))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
        }
        .padding(.horizontal, 4)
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
                        .font(CinemaTheme.numeric(11, weight: .semibold))
                        .foregroundStyle(CinemaTheme.kodakGold)
                    Spacer()
                    Button("修改出生年") {
                        selectedBirthYear = birthYear
                        editingBirthYear = true
                    }
                    .font(CinemaTheme.body(11, weight: .medium))
                    .foregroundStyle(CinemaTheme.silverHalideSecondary)
                }
            }
            .padding(.horizontal, 4)
        } else {
            VStack(spacing: 10) {
                Text("設定出生年份，沖洗專屬你的 4000 週人生膠捲")
                    .font(CinemaTheme.editorialSerif(15, weight: .bold))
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
                        .font(CinemaTheme.body(13, weight: .medium))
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
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(CinemaTheme.body(10, weight: .regular))
                .foregroundStyle(CinemaTheme.silverHalideSecondary)
        }
    }
}
