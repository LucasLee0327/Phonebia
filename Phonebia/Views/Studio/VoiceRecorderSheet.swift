import SwiftUI
import UIKit

public struct VoiceRecorderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var store = PhonebiaStore.shared
    @State private var recorder = CustomAudioRecorder.shared

    @State private var title: String = "快放下手機去睡覺"
    @State private var hasRecordedClip: Bool = false

    public init() {}

    public var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                HardwareCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderTag("RECORDER", title: "App 內錄製專屬提醒語音")
                        Text("你可以錄一段「罵自己」或給未來自己的清醒提醒，錄音檔案僅儲存於手機本機。")
                            .font(.caption)
                            .foregroundStyle(IndustrialTheme.inkSecondary)

                        TextField("錄音名稱（例如：別再滑了！）", text: $title)
                            .textFieldStyle(.roundedBorder)
                    }
                }

                HardwareCard(borderColor: recorder.isRecording ? IndustrialTheme.signalOrange.opacity(0.6) : IndustrialTheme.hairline) {
                    VStack(spacing: 16) {
                        HStack {
                            StatusLED(color: recorder.isRecording ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary, pulsing: recorder.isRecording)
                            Text(recorder.isRecording ? "RECORDING LIVE" : "READY")
                                .font(IndustrialTheme.mono(11, weight: .bold))
                                .foregroundStyle(recorder.isRecording ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary)
                            Spacer()
                            Text(formatDuration(recorder.elapsedSeconds))
                                .font(IndustrialTheme.mono(20, weight: .bold))
                                .foregroundStyle(IndustrialTheme.inkPrimary)
                        }

                        OscilloscopeView(
                            level: recorder.inputLevel,
                            barCount: 28,
                            color: IndustrialTheme.signalOrange,
                            active: recorder.isRecording
                        )
                        .padding(.horizontal, 8)
                        .padding(.vertical, 8)
                        .background(IndustrialTheme.elevatedSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                        if recorder.permissionDenied {
                            VStack(spacing: 8) {
                                Text("尚未取得麥克風權限，請至系統設定開啟。")
                                    .font(.caption)
                                    .foregroundStyle(IndustrialTheme.alertCrimson)
                                if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                                    Button("前往 iOS 設定開啟麥克風") {
                                        openURL(settingsURL)
                                    }
                                    .font(IndustrialTheme.mono(12, weight: .bold))
                                }
                            }
                        }

                        if let err = recorder.errorMessage {
                            Text(err)
                                .font(.caption)
                                .foregroundStyle(IndustrialTheme.alertCrimson)
                        }
                    }
                }

                Spacer()

                if recorder.isRecording {
                    Button {
                        HapticAlarmEngine.shared.playSuccessPulse()
                        if let saved = recorder.stopAndSave(name: title) {
                            store.addCustomSound(saved, selectImmediately: true)
                            hasRecordedClip = true
                            dismiss()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "stop.circle.fill")
                            Text("停止錄音並套用為警報音")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.safeEmerald, foreground: .black))
                } else {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        Task {
                            await recorder.startRecording()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "mic.circle.fill")
                            Text(hasRecordedClip ? "重新錄製" : "開始錄音")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.signalOrange))
                }
            }
            .padding(16)
            .background(IndustrialTheme.background.ignoresSafeArea())
            .navigationTitle("錄製提醒語音")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        recorder.cancelRecording()
                        dismiss()
                    }
                }
            }
            .onDisappear {
                if recorder.isRecording {
                    recorder.cancelRecording()
                }
            }
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}
