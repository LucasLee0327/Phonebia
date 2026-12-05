import SwiftUI

public struct SettingsLockedOverlayView: View {
    public let sectionTitle: String

    @State private var store = PhonebiaStore.shared
    @State private var enteredPIN: String = ""
    @State private var wrongAttempt: Bool = false

    public init(sectionTitle: String) {
        self.sectionTitle = sectionTitle
    }

    public var body: some View {
        ZStack {
            IndustrialTheme.background.ignoresSafeArea()

            VStack(spacing: 22) {
                VStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(IndustrialTheme.signalOrange.opacity(0.14))
                            .frame(width: 72, height: 72)
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(IndustrialTheme.signalOrange)
                    }

                    Text("SETTINGS LOCKED · \(sectionTitle)")
                        .font(IndustrialTheme.mono(11, weight: .bold))
                        .foregroundStyle(IndustrialTheme.signalOrange)
                        .tracking(1.0)

                    Text("輸入設定保護密碼以編輯")
                        .font(IndustrialTheme.display(20, weight: .bold))
                        .foregroundStyle(IndustrialTheme.inkPrimary)

                    Text("此密碼可防止衝動時自行調低音量、關閉規則或撤換提醒音效。")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                // PIN Dots
                HStack(spacing: 14) {
                    ForEach(0..<4, id: \.self) { idx in
                        Circle()
                            .fill(idx < enteredPIN.count
                                  ? (wrongAttempt ? IndustrialTheme.alertCrimson : IndustrialTheme.signalOrange)
                                  : IndustrialTheme.elevatedSurface)
                            .frame(width: 16, height: 16)
                            .overlay(
                                Circle()
                                    .strokeBorder(IndustrialTheme.hairline, lineWidth: 1)
                            )
                    }
                    if enteredPIN.count > 4 {
                        ForEach(4..<enteredPIN.count, id: \.self) { _ in
                            Circle()
                                .fill(wrongAttempt ? IndustrialTheme.alertCrimson : IndustrialTheme.signalOrange)
                                .frame(width: 16, height: 16)
                        }
                    }
                }
                .padding(.vertical, 6)

                if wrongAttempt {
                    Text("密碼錯誤，請再試一次")
                        .font(IndustrialTheme.mono(12, weight: .bold))
                        .foregroundStyle(IndustrialTheme.alertCrimson)
                }

                // Numeric Keypad
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(76), spacing: 14), count: 3), spacing: 14) {
                    ForEach(1...9, id: \.self) { digit in
                        keypadButton(label: "\(digit)") {
                            appendDigit("\(digit)")
                        }
                    }

                    keypadButton(label: "清除", isUtility: true) {
                        enteredPIN = ""
                        wrongAttempt = false
                    }

                    keypadButton(label: "0") {
                        appendDigit("0")
                    }

                    keypadButton(systemImage: "delete.left.fill", isUtility: true) {
                        if !enteredPIN.isEmpty {
                            enteredPIN.removeLast()
                            wrongAttempt = false
                        }
                    }
                }

                Button("解鎖設定") {
                    attemptUnlock()
                }
                .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.signalOrange))
                .frame(width: 240)
                .disabled(enteredPIN.count < 4)
            }
            .padding(24)
        }
    }

    private func keypadButton(
        label: String? = nil,
        systemImage: String? = nil,
        isUtility: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            HapticAlarmEngine.shared.playHardwareClick()
            action()
        } label: {
            ZStack {
                Circle()
                    .fill(isUtility ? IndustrialTheme.elevatedSurface : IndustrialTheme.surface)
                    .frame(width: 68, height: 68)
                    .overlay(Circle().strokeBorder(IndustrialTheme.hairline, lineWidth: 1))
                if let label {
                    Text(label)
                        .font(isUtility ? IndustrialTheme.mono(13, weight: .bold) : IndustrialTheme.mono(24, weight: .bold))
                        .foregroundStyle(isUtility ? IndustrialTheme.inkSecondary : IndustrialTheme.inkPrimary)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.title3)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func appendDigit(_ d: String) {
        guard enteredPIN.count < 6 else { return }
        wrongAttempt = false
        enteredPIN.append(d)
        if enteredPIN.count >= 4 {
            if store.unlockSettings(with: enteredPIN) {
                HapticAlarmEngine.shared.playSuccessPulse()
                enteredPIN = ""
            } else if enteredPIN.count == 6 {
                triggerWrongFeedback()
            }
        }
    }

    private func attemptUnlock() {
        if store.unlockSettings(with: enteredPIN) {
            HapticAlarmEngine.shared.playSuccessPulse()
            enteredPIN = ""
            wrongAttempt = false
        } else {
            triggerWrongFeedback()
        }
    }

    private func triggerWrongFeedback() {
        HapticAlarmEngine.shared.playWarningBump()
        wrongAttempt = true
        enteredPIN = ""
    }
}

public struct PasscodeSetupSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store = PhonebiaStore.shared

    @State private var firstPIN: String = ""
    @State private var confirmPIN: String = ""
    @State private var currentPINToDisable: String = ""
    @State private var errorMessage: String?

    public init() {}

    public var body: some View {
        NavigationStack {
            Form {
                if store.state.settingsLockEnabled {
                    Section("目前已啟用設定保護密碼") {
                        Text("當你切離 App 或手動點右上角鎖頭後，必須輸入密碼才能修改規則、音效或圖片。")
                            .font(.caption)
                            .foregroundStyle(IndustrialTheme.inkSecondary)

                        Button("立即重新鎖定設定頁面") {
                            store.relockSettings()
                            dismiss()
                        }
                        .foregroundStyle(IndustrialTheme.cautionAmber)
                    }

                    Section("解除密碼鎖定") {
                        SecureField("輸入目前密碼以關閉保護", text: $currentPINToDisable)
                            .keyboardType(.numberPad)
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(IndustrialTheme.alertCrimson)
                        }
                        Button("確認移除設定密碼", role: .destructive) {
                            if store.disableSettingsPasscode(with: currentPINToDisable) {
                                HapticAlarmEngine.shared.playSuccessPulse()
                                dismiss()
                            } else {
                                HapticAlarmEngine.shared.playWarningBump()
                                errorMessage = "密碼不正確，無法移除保護。"
                            }
                        }
                        .disabled(currentPINToDisable.count < 4)
                    }
                } else {
                    Section("設定 4～6 位數字密碼") {
                        SecureField("輸入密碼（4～6 位數字）", text: $firstPIN)
                            .keyboardType(.numberPad)
                        SecureField("再次確認密碼", text: $confirmPIN)
                            .keyboardType(.numberPad)

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(IndustrialTheme.alertCrimson)
                        }
                    }

                    Section("注意事項") {
                        Text("請務必記住密碼，或交由可信任的朋友保管。為了防範自己繞開戒除機制，App 內沒有忘記密碼的後門（忘記只能重裝 App）。")
                            .font(.caption)
                            .foregroundStyle(IndustrialTheme.inkSecondary)

                        Button("啟用設定密碼鎖") {
                            let p1 = firstPIN.trimmingCharacters(in: .whitespacesAndNewlines)
                            let p2 = confirmPIN.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard p1.count >= 4, p1.count <= 6, p1.allSatisfy(\.isNumber) else {
                                errorMessage = "密碼需為 4 至 6 位純數字。"
                                return
                            }
                            guard p1 == p2 else {
                                errorMessage = "兩次輸入的密碼不一致。"
                                return
                            }
                            store.enableSettingsPasscode(p1)
                            HapticAlarmEngine.shared.playSuccessPulse()
                            dismiss()
                        }
                        .foregroundStyle(IndustrialTheme.signalOrange)
                    }
                }
            }
            .navigationTitle("設定密碼保護")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("關閉") { dismiss() }
                }
            }
        }
    }
}
