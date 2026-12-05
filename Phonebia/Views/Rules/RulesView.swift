import SwiftUI

public struct RulesView: View {
    @State private var store = PhonebiaStore.shared
    @State private var showAddApp = false
    @State private var editingSchedule: ScheduleRule?
    @State private var showNewSchedule = false
    @State private var lockErrorAlert = false
    @State private var showPasscodeSetup = false

    public init() {}

    public var body: some View {
        NavigationStack {
            Group {
                if store.requiresPasscodeForSettings {
                    SettingsLockedOverlayView(sectionTitle: "RULES")
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            monitoredAppsSection
                            schedulesSection
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                }
            }
            .background(IndustrialTheme.background.ignoresSafeArea())
            .navigationTitle("封鎖規則與名單")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showPasscodeSetup = true
                    } label: {
                        Image(systemName: store.state.settingsLockEnabled ? "lock.fill" : "lock.open")
                            .font(.subheadline.bold())
                            .foregroundStyle(store.state.settingsLockEnabled ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary)
                    }
                }
                if !store.requiresPasscodeForSettings {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button {
                                showAddApp = true
                            } label: {
                                Label("新增受控 App", systemImage: "plus.app")
                            }
                            Button {
                                showNewSchedule = true
                            } label: {
                                Label("新增禁用時段", systemImage: "clock.badge.plus")
                            }
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddApp) {
                AddAppSheet()
            }
            .sheet(isPresented: $showNewSchedule) {
                ScheduleEditorSheet(existing: nil)
            }
            .sheet(item: $editingSchedule) { rule in
                ScheduleEditorSheet(existing: rule)
            }
            .sheet(isPresented: $showPasscodeSetup) {
                PasscodeSetupSheet()
            }
            .alert("規則已進入反作弊鎖定", isPresented: $lockErrorAlert) {
                Button("明白", role: .cancel) {}
            } message: {
                Text("此排程目前處於 Lock-in 鎖定保護期間，結束前無法停用或刪除。")
            }
        }
    }

    private var monitoredAppsSection: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionHeaderTag("APPS", title: "受控 APP 清單")
                    Button {
                        showAddApp = true
                    } label: {
                        Text("+ 新增")
                            .font(IndustrialTheme.mono(11, weight: .bold))
                            .foregroundStyle(IndustrialTheme.signalOrange)
                    }
                }

                ForEach(store.state.monitoredApps) { app in
                    HStack(spacing: 12) {
                        Image(systemName: app.symbolName)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(IndustrialTheme.color(fromHex: app.accentHex))
                            .frame(width: 34, height: 34)
                            .background(IndustrialTheme.elevatedSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(app.name)
                                .font(IndustrialTheme.display(15, weight: .bold))
                            HStack(spacing: 8) {
                                Text(app.strictness.displayName)
                                    .font(IndustrialTheme.mono(10, weight: .medium))
                                    .foregroundStyle(IndustrialTheme.inkSecondary)
                                if !app.urlScheme.isEmpty {
                                    Text(app.urlScheme)
                                        .font(IndustrialTheme.mono(10, weight: .regular))
                                        .foregroundStyle(IndustrialTheme.inkSecondary)
                                }
                            }
                        }

                        Spacer()

                        Picker("嚴格度", selection: Binding(
                            get: { app.strictness },
                            set: { newStrictness in
                                var copy = app
                                copy.strictness = newStrictness
                                store.updateMonitoredApp(copy)
                            }
                        )) {
                            Text("標準").tag(StrictnessLevel.standard)
                            Text("極嚴格").tag(StrictnessLevel.strict)
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()

                        Toggle("", isOn: Binding(
                            get: { app.isEnabled },
                            set: { _ in
                                HapticAlarmEngine.shared.playHardwareClick()
                                store.toggleAppEnabled(id: app.id)
                            }
                        ))
                        .labelsHidden()
                        .tint(IndustrialTheme.signalOrange)

                        Button(role: .destructive) {
                            store.deleteMonitoredApp(id: app.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                        }
                    }
                    .padding(10)
                    .background(IndustrialTheme.elevatedSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
    }

    private var schedulesSection: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionHeaderTag("SCHED", title: "禁止開啟時段排程")
                    Button {
                        showNewSchedule = true
                    } label: {
                        Text("+ 新增時段")
                            .font(IndustrialTheme.mono(11, weight: .bold))
                            .foregroundStyle(IndustrialTheme.signalOrange)
                    }
                }

                ForEach(store.state.schedules) { rule in
                    let isLocked = rule.isLockedIn()
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(rule.title)
                                        .font(IndustrialTheme.display(16, weight: .bold))
                                        .foregroundStyle(IndustrialTheme.inkPrimary)
                                    if isLocked {
                                        Label("已鎖定防作弊", systemImage: "lock.shield.fill")
                                            .font(IndustrialTheme.mono(10, weight: .bold))
                                            .foregroundStyle(IndustrialTheme.cautionAmber)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(IndustrialTheme.cautionAmber.opacity(0.16))
                                            .clipShape(RoundedRectangle(cornerRadius: 5))
                                    }
                                }
                                Text("\(rule.formattedTimeRange)  ·  \(rule.formattedWeekdays)")
                                    .font(IndustrialTheme.mono(12, weight: .medium))
                                    .foregroundStyle(IndustrialTheme.inkSecondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { rule.isEnabled },
                                set: { _ in
                                    if !store.toggleSchedule(id: rule.id) {
                                        HapticAlarmEngine.shared.playWarningBump()
                                        lockErrorAlert = true
                                    } else {
                                        HapticAlarmEngine.shared.playHardwareClick()
                                    }
                                }
                            ))
                            .labelsHidden()
                            .tint(IndustrialTheme.signalOrange)
                        }

                        ScheduleTimelineStrip(rule: rule)

                        HStack(spacing: 10) {
                            Button("編輯時段") {
                                editingSchedule = rule
                            }
                            .font(IndustrialTheme.mono(11, weight: .semibold))
                            .foregroundStyle(IndustrialTheme.inkPrimary)

                            if !isLocked {
                                Menu("防作弊鎖定") {
                                    Button("鎖定 6 小時（今晚防偷改）") {
                                        _ = store.lockSchedule(id: rule.id, hours: 6)
                                    }
                                    Button("鎖定 12 小時") {
                                        _ = store.lockSchedule(id: rule.id, hours: 12)
                                    }
                                    Button("鎖定 24 小時") {
                                        _ = store.lockSchedule(id: rule.id, hours: 24)
                                    }
                                }
                                .font(IndustrialTheme.mono(11, weight: .semibold))
                                .foregroundStyle(IndustrialTheme.cautionAmber)
                            } else if let until = rule.lockInUntil {
                                Text("鎖定至 \(until.formatted(date: .omitted, time: .shortened))")
                                    .font(IndustrialTheme.mono(10, weight: .medium))
                                    .foregroundStyle(IndustrialTheme.cautionAmber)
                            }

                            Spacer()

                            Button(role: .destructive) {
                                if !store.deleteSchedule(id: rule.id) {
                                    lockErrorAlert = true
                                }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(isLocked ? IndustrialTheme.hairline : IndustrialTheme.inkSecondary)
                            }
                        }
                    }
                    .padding(12)
                    .background(IndustrialTheme.elevatedSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }
}

public struct ScheduleTimelineStrip: View {
    public let rule: ScheduleRule

    public init(rule: ScheduleRule) {
        self.rule = rule
    }

    public var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let startRatio = CGFloat(rule.startMinute) / 1440.0
            let endRatio = CGFloat(rule.endMinute) / 1440.0
            let activeColor = rule.isEnabled ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary.opacity(0.4)

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(IndustrialTheme.background)
                    .frame(height: 8)

                if !rule.isOvernight {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(activeColor)
                        .frame(width: max(4, (endRatio - startRatio) * w), height: 8)
                        .offset(x: startRatio * w)
                } else {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(activeColor)
                        .frame(width: max(4, endRatio * w), height: 8)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(activeColor)
                        .frame(width: max(4, (1.0 - startRatio) * w), height: 8)
                        .offset(x: startRatio * w)
                }
            }
        }
        .frame(height: 8)
    }
}
