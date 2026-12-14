import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

public struct AlarmStudioView: View {
    @State private var store = PhonebiaStore.shared
    @State private var audio = AlarmAudioEngine.shared
    @State private var coordinator = AlarmCoordinator.shared

    @State private var showVoiceRecorder: Bool = false
    @State private var showAudioImporter: Bool = false
    @State private var showMediaImporter: Bool = false
    @State private var pickedPhotoItems: [PhotosPickerItem] = []

    @State private var showExtremeWarning: Bool = false
    @State private var pendingExtremeTheme: WarningTheme?
    @State private var pendingExtremeSound: AlarmSoundProfile?

    @State private var showPasscodeSetup: Bool = false
    @State private var newCustomQuote: String = ""
    @State private var mediaErrorMessage: String?

    public let isEmbedded: Bool

    public init(isEmbedded: Bool = false) {
        self.isEmbedded = isEmbedded
    }

    public var body: some View {
        if isEmbedded {
            studioBodyContent
        } else {
            NavigationStack {
                Group {
                    if store.requiresPasscodeForSettings {
                        SettingsLockedOverlayView(sectionTitle: "ALARM STUDIO")
                    } else {
                        studioScrollContent
                    }
                }
                .background(IndustrialTheme.background.ignoresSafeArea())
                .navigationTitle("警報與視覺實驗室")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            showPasscodeSetup = true
                        } label: {
                            Image(systemName: store.state.settingsLockEnabled ? "lock.fill" : "lock.open")
                                .font(.subheadline.bold())
                                .foregroundStyle(store.state.settingsLockEnabled ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary)
                        }
                        .accessibilityLabel("設定密碼保護")
                    }
                }
                .sheet(isPresented: $showVoiceRecorder) {
                    VoiceRecorderSheet()
                }
                .sheet(isPresented: $showPasscodeSetup) {
                    PasscodeSetupSheet()
                }
                .sheet(isPresented: $showExtremeWarning) {
                    ExtremeModeWarningSheet {
                        if let theme = pendingExtremeTheme {
                            updateSettings { $0.theme = theme }
                        }
                        if let sound = pendingExtremeSound {
                            updateSettings { $0.soundProfile = sound }
                        }
                        pendingExtremeTheme = nil
                        pendingExtremeSound = nil
                    }
                }
                .onChange(of: pickedPhotoItems) { _, items in
                    guard !items.isEmpty else { return }
                    Task {
                        await handlePickedPhotoItems(items)
                    }
                }
                .onDisappear {
                    if audio.isPreviewing {
                        audio.stop(restoreVolume: false)
                    }
                }
            }
        }
    }

    private var studioBodyContent: some View {
        VStack(spacing: 16) {
            themeSelectorCard
            customMediaCard
            quoteBankCard
            customAudioCard
            builtInAudioCard
            extremeAudioCard
            audioPhysicsCard

            Button {
                HapticAlarmEngine.shared.playWarningBump()
                coordinator.triggerTestAlarm(customSettings: settings)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.square.fill")
                    Text("全螢幕實戰試拉警報")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.signalOrange))
        }
        .sheet(isPresented: $showVoiceRecorder) {
            VoiceRecorderSheet()
        }
        .sheet(isPresented: $showExtremeWarning) {
            ExtremeModeWarningSheet {
                if let theme = pendingExtremeTheme {
                    updateSettings { $0.theme = theme }
                }
                if let sound = pendingExtremeSound {
                    updateSettings { $0.soundProfile = sound }
                }
                pendingExtremeTheme = nil
                pendingExtremeSound = nil
            }
        }
        .onChange(of: pickedPhotoItems) { _, items in
            guard !items.isEmpty else { return }
            Task {
                await handlePickedPhotoItems(items)
            }
        }
        .onDisappear {
            if audio.isPreviewing {
                audio.stop(restoreVolume: false)
            }
        }
    }

    private var settings: AlarmSettings {
        store.state.alarmSettings
    }

    private var studioScrollContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                themeSelectorCard
                customMediaCard
                quoteBankCard
                customAudioCard
                builtInAudioCard
                extremeAudioCard
                audioPhysicsCard

                Button {
                    HapticAlarmEngine.shared.playWarningBump()
                    coordinator.triggerTestAlarm(customSettings: settings)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.square.fill")
                        Text("全螢幕實戰試拉警報")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(TactileButtonStyle(fill: IndustrialTheme.signalOrange))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    // MARK: - 1. Theme Selector

    private var themeSelectorCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeaderTag("VISUAL", title: "警告畫面視覺主題")

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(WarningTheme.allCases) { theme in
                        let selected = settings.theme == theme
                        let locked = theme.isExtreme && !settings.extremeModeUnlocked

                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            if locked {
                                pendingExtremeTheme = theme
                                pendingExtremeSound = nil
                                showExtremeWarning = true
                            } else {
                                updateSettings { $0.theme = theme }
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(theme.shortCode)
                                        .font(IndustrialTheme.mono(10, weight: .bold))
                                        .foregroundStyle(selected ? .white : (theme.isExtreme ? IndustrialTheme.alertCrimson : IndustrialTheme.signalOrange))
                                    Spacer()
                                    if locked {
                                        Image(systemName: "lock.fill")
                                            .font(.caption)
                                            .foregroundStyle(IndustrialTheme.inkSecondary)
                                    } else if selected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.white)
                                    }
                                }
                                Text(themeNameShort(theme))
                                    .font(IndustrialTheme.display(15, weight: .bold))
                                    .foregroundStyle(selected ? .white : IndustrialTheme.inkPrimary)
                                Text(theme.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(selected ? .white.opacity(0.85) : IndustrialTheme.inkSecondary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, minHeight: 100, alignment: .topLeading)
                            .background(selected ? themePreviewColor(theme) : IndustrialTheme.elevatedSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(selected ? Color.white.opacity(0.3) : IndustrialTheme.hairline, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 2. Custom Image & GIF Upload

    private var customMediaCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeaderTag("MEDIA", title: "自訂警告圖片 / 動態 GIF", trailing: "支援多選與輪播")

                HStack(spacing: 10) {
                    PhotosPicker(selection: $pickedPhotoItems, maxSelectionCount: 10, matching: .images) {
                        HStack(spacing: 6) {
                            Image(systemName: "photo.on.rectangle.angled")
                            Text("從相簿選擇照片 / GIF")
                                .font(IndustrialTheme.mono(12, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(IndustrialTheme.elevatedSurface)
                        .foregroundStyle(IndustrialTheme.inkPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }

                    Button {
                        showMediaImporter = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "folder.badge.plus")
                            Text("匯入圖片/GIF")
                                .font(IndustrialTheme.mono(12, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(IndustrialTheme.elevatedSurface)
                        .foregroundStyle(IndustrialTheme.inkPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }

                if let mediaErrorMessage {
                    Text(mediaErrorMessage)
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.alertCrimson)
                }

                if store.state.customMedia.isEmpty {
                    Text("尚未上傳圖片或 GIF。可一次選擇多張照片或動圖，觸發時單張固定或隨機輪播滿版呈現。")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Picker("播放模式", selection: Binding(
                            get: { settings.customMediaShuffleEnabled },
                            set: { enabled in
                                HapticAlarmEngine.shared.playHardwareClick()
                                updateSettings {
                                    $0.customMediaShuffleEnabled = enabled
                                    $0.theme = .customMedia
                                    if enabled && $0.shuffledCustomMediaIDs.isEmpty {
                                        $0.shuffledCustomMediaIDs = Set(store.state.customMedia.map(\.id))
                                    }
                                }
                            }
                        )) {
                            Text("固定單張").tag(false)
                            Text("多張隨機輪播").tag(true)
                        }
                        .pickerStyle(.segmented)

                        if settings.customMediaShuffleEnabled {
                            let validSelectedCount = store.state.customMedia.filter {
                                settings.shuffledCustomMediaIDs.contains($0.id)
                            }.count
                            HStack {
                                Text("已勾選 \(validSelectedCount) / \(store.state.customMedia.count) 張隨機輪播")
                                    .font(IndustrialTheme.mono(11, weight: .semibold))
                                    .foregroundStyle(IndustrialTheme.silentCyan)
                                Spacer()
                                Button("全選") {
                                    updateSettings {
                                        $0.shuffledCustomMediaIDs = Set(store.state.customMedia.map(\.id))
                                        $0.theme = .customMedia
                                    }
                                }
                                .font(IndustrialTheme.mono(11, weight: .bold))
                                .foregroundStyle(IndustrialTheme.signalOrange)

                                Button("取消全選") {
                                    updateSettings {
                                        $0.shuffledCustomMediaIDs.removeAll()
                                    }
                                }
                                .font(IndustrialTheme.mono(11, weight: .semibold))
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                            }
                        } else {
                            Text("點選縮圖即可指定固定顯示的背景圖片或 GIF。")
                                .font(.caption2)
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(store.state.customMedia) { item in
                                let isSelectedSingle = !settings.customMediaShuffleEnabled
                                    && settings.selectedCustomMediaID == item.id
                                let isInShufflePool = settings.customMediaShuffleEnabled
                                    && settings.shuffledCustomMediaIDs.contains(item.id)
                                let isHighlighted = settings.theme == .customMedia && (isSelectedSingle || isInShufflePool)

                                ZStack(alignment: .topTrailing) {
                                    Button {
                                        HapticAlarmEngine.shared.playHardwareClick()
                                        updateSettings {
                                            $0.theme = .customMedia
                                            if $0.customMediaShuffleEnabled {
                                                if $0.shuffledCustomMediaIDs.contains(item.id) {
                                                    $0.shuffledCustomMediaIDs.remove(item.id)
                                                } else {
                                                    $0.shuffledCustomMediaIDs.insert(item.id)
                                                }
                                            } else {
                                                $0.selectedCustomMediaID = item.id
                                            }
                                        }
                                    } label: {
                                        VStack(alignment: .leading, spacing: 4) {
                                            ZStack(alignment: .topLeading) {
                                                AnimatedMediaView(item: item, maxPixelSize: 360)
                                                    .frame(width: 96, height: 118)
                                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 9)
                                                            .strokeBorder(
                                                                isHighlighted ? IndustrialTheme.signalOrange : IndustrialTheme.hairline,
                                                                lineWidth: isHighlighted ? 2.5 : 1
                                                            )
                                                    )

                                                if settings.customMediaShuffleEnabled {
                                                    Image(systemName: isInShufflePool ? "checkmark.circle.fill" : "circle")
                                                        .font(.subheadline.bold())
                                                        .foregroundStyle(isInShufflePool ? IndustrialTheme.signalOrange : .white.opacity(0.85))
                                                        .background(Circle().fill(Color.black.opacity(0.55)))
                                                        .padding(5)
                                                } else if isSelectedSingle {
                                                    Image(systemName: "pin.circle.fill")
                                                        .font(.subheadline.bold())
                                                        .foregroundStyle(IndustrialTheme.signalOrange)
                                                        .background(Circle().fill(Color.black.opacity(0.55)))
                                                        .padding(5)
                                                }
                                            }

                                            HStack(spacing: 4) {
                                                if item.isGIF {
                                                    Text("GIF")
                                                        .font(IndustrialTheme.mono(9, weight: .bold))
                                                        .foregroundStyle(IndustrialTheme.silentCyan)
                                                }
                                                Text(item.name)
                                                    .font(.caption2)
                                                    .foregroundStyle(IndustrialTheme.inkPrimary)
                                                    .lineLimit(1)
                                            }
                                            .frame(width: 96, alignment: .leading)
                                        }
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        store.deleteCustomMedia(id: item.id)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.caption)
                                            .foregroundStyle(.white)
                                            .background(Circle().fill(Color.black.opacity(0.65)))
                                    }
                                    .offset(x: -4, y: 4)
                                }
                            }
                        }
                    }
                }
            }
        }
        .fileImporter(
            isPresented: $showMediaImporter,
            allowedContentTypes: [.image, .gif],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                var importedAny = false
                for url in urls {
                    do {
                        let item = try CustomMediaManager.importMediaFile(from: url)
                        store.addCustomMedia(item, selectImmediately: !settings.customMediaShuffleEnabled)
                        importedAny = true
                    } catch {
                        mediaErrorMessage = "圖片匯入失敗：\(error.localizedDescription)"
                    }
                }
                if importedAny {
                    mediaErrorMessage = nil
                }
            }
        }
    }

    // MARK: - 3. Warning Quote Bank & Custom Quotes

    private var quoteBankCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeaderTag("QUOTES", title: "警告語錄詞庫（觸發時隨機輪流顯示）")

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    ForEach(WarningCopyCategory.allCases) { category in
                        let enabled = settings.enabledQuoteCategories.contains(category)
                        Button {
                            HapticAlarmEngine.shared.playHardwareClick()
                            updateSettings {
                                if enabled {
                                    $0.enabledQuoteCategories.remove(category)
                                } else {
                                    $0.enabledQuoteCategories.insert(category)
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: enabled ? "checkmark.circle.fill" : "circle")
                                    .font(.caption)
                                Text(category.displayName)
                                    .font(IndustrialTheme.mono(12, weight: .bold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(enabled ? IndustrialTheme.signalOrange.opacity(0.18) : IndustrialTheme.elevatedSurface)
                            .foregroundStyle(enabled ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(enabled ? IndustrialTheme.signalOrange.opacity(0.5) : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let firstEnabled = WarningCopyCategory.allCases.first(where: { settings.enabledQuoteCategories.contains($0) }),
                   let sample = firstEnabled.quotes.first {
                    Text("詞庫範例（\(firstEnabled.displayName)）：「\(sample)」")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                }

                Divider().overlay(IndustrialTheme.hairline)

                Text("新增自訂語錄")
                    .font(IndustrialTheme.mono(11, weight: .bold))
                    .foregroundStyle(IndustrialTheme.inkSecondary)

                HStack(spacing: 8) {
                    TextField("輸入你想對自己說的話...", text: $newCustomQuote)
                        .textFieldStyle(.roundedBorder)
                    Button("加入") {
                        let trimmed = newCustomQuote.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        HapticAlarmEngine.shared.playSuccessPulse()
                        updateSettings { $0.customQuotes.insert(trimmed, at: 0) }
                        newCustomQuote = ""
                    }
                    .font(IndustrialTheme.mono(12, weight: .bold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(IndustrialTheme.signalOrange)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .disabled(newCustomQuote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                ForEach(Array(settings.customQuotes.enumerated()), id: \.offset) { index, quote in
                    HStack {
                        Text("「\(quote)」")
                            .font(.caption)
                            .foregroundStyle(IndustrialTheme.inkPrimary)
                        Spacer()
                        Button(role: .destructive) {
                            updateSettings {
                                if index < $0.customQuotes.count {
                                    $0.customQuotes.remove(at: index)
                                }
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption2)
                                .foregroundStyle(IndustrialTheme.inkSecondary)
                        }
                    }
                    .padding(8)
                    .background(IndustrialTheme.elevatedSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                }
            }
        }
    }

    // MARK: - 4. Custom Audio / Voice Recorder / Shuffle

    private var customAudioCard: some View {
        HardwareCard(borderColor: settings.soundProfile == .customAudio ? IndustrialTheme.signalOrange.opacity(0.5) : IndustrialTheme.hairline) {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeaderTag(
                    "CUSTOM AUDIO",
                    title: "自訂錄音／音樂／音效庫",
                    trailing: settings.soundProfile == .customAudio ? "使用中" : "未啟用"
                )

                HStack(spacing: 10) {
                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showVoiceRecorder = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "mic.fill")
                            Text("錄製提醒／罵自己語音")
                                .font(IndustrialTheme.mono(11, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(IndustrialTheme.signalOrange.opacity(0.18))
                        .foregroundStyle(IndustrialTheme.signalOrange)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }

                    Button {
                        HapticAlarmEngine.shared.playHardwareClick()
                        showAudioImporter = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.down")
                            Text("從檔案匯入音效/音樂")
                                .font(IndustrialTheme.mono(11, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(IndustrialTheme.elevatedSurface)
                        .foregroundStyle(IndustrialTheme.inkPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }

                if store.state.customSounds.isEmpty {
                    Text("尚未加入自訂音訊。可按左鍵直接錄一段語音，或匯入 MP3 / M4A / WAV 檔。")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                } else {
                    Toggle("隨機輪播所有自訂錄音／音效（防大腦免疫）", isOn: Binding(
                        get: { settings.customSoundShuffleEnabled },
                        set: { val in
                            updateSettings {
                                $0.customSoundShuffleEnabled = val
                                $0.soundProfile = .customAudio
                            }
                        }
                    ))
                    .font(.subheadline)
                    .tint(IndustrialTheme.signalOrange)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("每遍播放之間的停頓間隔（聽起來更自然、不鬼畜）")
                            .font(.caption)
                            .foregroundStyle(IndustrialTheme.inkSecondary)
                        Picker("循環停頓", selection: Binding(
                            get: { settings.customLoopPauseSeconds },
                            set: { val in updateSettings { $0.customLoopPauseSeconds = val } }
                        )) {
                            Text("無停頓").tag(0.0)
                            Text("0.8 秒").tag(0.8)
                            Text("1.2 秒").tag(1.2)
                            Text("2.0 秒").tag(2.0)
                        }
                        .pickerStyle(.segmented)
                    }

                    ForEach(store.state.customSounds) { item in
                        let isSelected = settings.soundProfile == .customAudio
                            && (settings.customSoundShuffleEnabled || settings.selectedCustomSoundID == item.id)
                        let previewingThis = audio.isPreviewing && audio.activeCustomSoundID == item.id

                        HStack(spacing: 10) {
                            Button {
                                HapticAlarmEngine.shared.playHardwareClick()
                                updateSettings {
                                    $0.soundProfile = .customAudio
                                    $0.selectedCustomSoundID = item.id
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                                        .foregroundStyle(isSelected ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.name)
                                            .font(IndustrialTheme.display(14, weight: .bold))
                                            .foregroundStyle(IndustrialTheme.inkPrimary)
                                        HStack(spacing: 6) {
                                            Text(item.source.badgeLabel)
                                                .font(IndustrialTheme.mono(9, weight: .bold))
                                                .foregroundStyle(IndustrialTheme.silentCyan)
                                            Text(item.formattedDuration)
                                                .font(IndustrialTheme.mono(10))
                                                .foregroundStyle(IndustrialTheme.inkSecondary)
                                        }
                                    }
                                    Spacer()
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                if previewingThis {
                                    audio.stop(restoreVolume: false)
                                } else {
                                    audio.previewCustomSound(item, settings: settings, duration: 8.0)
                                }
                            } label: {
                                Image(systemName: previewingThis ? "stop.fill" : "play.fill")
                                    .font(.caption)
                                    .foregroundStyle(.white)
                                    .frame(width: 28, height: 28)
                                    .background(previewingThis ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary.opacity(0.45))
                                    .clipShape(Circle())
                            }

                            Button(role: .destructive) {
                                store.deleteCustomSound(id: item.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(IndustrialTheme.inkSecondary)
                            }
                        }
                        .padding(10)
                        .background(IndustrialTheme.elevatedSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
        .fileImporter(
            isPresented: $showAudioImporter,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                if let item = try? CustomAudioRecorder.shared.importAudioFile(from: url) {
                    store.addCustomSound(item, selectImmediately: true)
                }
            }
        }
    }

    // MARK: - 5. Built-in Standard & Extreme Audio

    private var builtInAudioCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeaderTag(
                    "ACOUSTIC",
                    title: "內建清醒警報音（零驚嚇創傷調音）",
                    trailing: audio.isHeadphoneConnected ? "耳機保護上限 55%" : "揚聲器模式"
                )

                OscilloscopeView(
                    level: audio.currentMeterLevel,
                    color: IndustrialTheme.signalOrange,
                    active: audio.isPlaying
                )
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(IndustrialTheme.elevatedSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10))

                ForEach(AlarmSoundProfile.standardBuiltInProfiles) { profile in
                    soundProfileRow(profile, locked: false)
                }
            }
        }
    }

    private var extremeAudioCard: some View {
        HardwareCard(borderColor: settings.extremeModeUnlocked ? IndustrialTheme.alertCrimson.opacity(0.45) : IndustrialTheme.hairline) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    SectionHeaderTag("EXTREME", title: "極端高壓警報音區（非預設）")
                    if settings.extremeModeUnlocked {
                        Button("重新上鎖") {
                            store.relockExtremeMode()
                        }
                        .font(IndustrialTheme.mono(10, weight: .bold))
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                    }
                }

                if !settings.extremeModeUnlocked {
                    Text("包含較尖銳高頻與核廠式警示音。為避免過度驚嚇或誘發警報恐懼，預設已鎖定。")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)

                    Button {
                        pendingExtremeTheme = nil
                        pendingExtremeSound = nil
                        showExtremeWarning = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "lock.fill")
                            Text("查看風險說明並解鎖極端警報")
                        }
                        .font(IndustrialTheme.mono(12, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(IndustrialTheme.elevatedSurface)
                        .foregroundStyle(IndustrialTheme.alertCrimson)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                } else {
                    ForEach(AlarmSoundProfile.extremeBuiltInProfiles) { profile in
                        soundProfileRow(profile, locked: false)
                    }
                }
            }
        }
    }

    private func soundProfileRow(_ profile: AlarmSoundProfile, locked: Bool) -> some View {
        let selected = settings.soundProfile == profile
        let previewingThis = audio.isPreviewing && audio.activeProfile == profile

        return HStack(spacing: 10) {
            Button {
                HapticAlarmEngine.shared.playHardwareClick()
                if locked {
                    pendingExtremeSound = profile
                    showExtremeWarning = true
                } else {
                    updateSettings { $0.soundProfile = profile }
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                        .foregroundStyle(selected ? (profile.isExtreme ? IndustrialTheme.alertCrimson : IndustrialTheme.signalOrange) : IndustrialTheme.inkSecondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(profile.displayName)
                            .font(IndustrialTheme.display(14, weight: .bold))
                            .foregroundStyle(IndustrialTheme.inkPrimary)
                        Text(profile.technicalTag)
                            .font(IndustrialTheme.mono(10))
                            .foregroundStyle(IndustrialTheme.inkSecondary)
                    }
                    Spacer()
                }
            }
            .buttonStyle(.plain)

            Button {
                if previewingThis {
                    audio.stop(restoreVolume: false)
                } else {
                    audio.preview(profile: profile, settings: settings, duration: 3.0)
                }
            } label: {
                Image(systemName: previewingThis ? "stop.fill" : "play.fill")
                    .font(.caption)
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(previewingThis ? IndustrialTheme.signalOrange : IndustrialTheme.inkSecondary.opacity(0.45))
                    .clipShape(Circle())
            }
        }
        .padding(10)
        .background(IndustrialTheme.elevatedSurface)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - 6. Physics & Behavior Controls

    private var audioPhysicsCard: some View {
        HardwareCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeaderTag("OUTPUT", title: "聲學優先權與觸覺設定")

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("警報輸出音量")
                            .font(.subheadline.bold())
                        Spacer()
                        Text("\(Int(settings.alarmVolume * 100))%")
                            .font(IndustrialTheme.mono(13, weight: .bold))
                            .foregroundStyle(IndustrialTheme.signalOrange)
                    }
                    Slider(
                        value: Binding(
                            get: { settings.alarmVolume },
                            set: { v in updateSettings { $0.alarmVolume = v } }
                        ),
                        in: 0.15...1.0,
                        step: 0.05
                    )
                    .tint(IndustrialTheme.signalOrange)
                }

                Toggle("無視靜音鍵強制發聲（鬧鐘級通道）", isOn: binding(\.bypassSilentSwitch))
                Toggle("觸發時自動調高系統媒體音量", isOn: binding(\.boostSystemVolume))
                Toggle("關閉警報後自動還原原本音量", isOn: binding(\.restoreOriginalVolumeOnDismiss))
                Toggle("耳機聽力安全保護（耳機上限 55%）", isOn: binding(\.headphoneSafetyCap))
                Toggle("CoreHaptics 觸覺提醒震動", isOn: binding(\.hapticsEnabled))

                Divider().overlay(IndustrialTheme.hairline)

                VStack(alignment: .leading, spacing: 6) {
                    Text("手滑誤觸緩衝窗（延後發聲）")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                    Picker("緩衝窗", selection: binding(\.graceWindowSeconds)) {
                        Text("立即 (0s)").tag(0.0)
                        Text("0.8 秒").tag(0.8)
                        Text("1.5 秒").tag(1.5)
                    }
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("音量漸強曲線（建議保留 2s 避免跳嚇）")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                    Picker("漸強", selection: binding(\.rampUpSeconds)) {
                        Text("瞬間").tag(0.0)
                        Text("2 秒漸強").tag(2.0)
                        Text("4 秒漸強").tag(4.0)
                    }
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("確認關閉手勢")
                        .font(.caption)
                        .foregroundStyle(IndustrialTheme.inkSecondary)
                    Picker("關閉方式", selection: binding(\.dismissStyle)) {
                        ForEach(DismissStyle.allCases) { style in
                            Text(style.displayName).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .tint(IndustrialTheme.signalOrange)
        }
    }

    // MARK: - Helpers

    private func updateSettings(_ mutate: (inout AlarmSettings) -> Void) {
        var copy = store.state.alarmSettings
        mutate(&copy)
        store.updateAlarmSettings(copy)
    }

    private func binding<T>(_ keyPath: WritableKeyPath<AlarmSettings, T>) -> Binding<T> {
        Binding(
            get: { store.state.alarmSettings[keyPath: keyPath] },
            set: { newValue in
                updateSettings { $0[keyPath: keyPath] = newValue }
            }
        )
    }

    private func handlePickedPhotoItems(_ items: [PhotosPickerItem]) async {
        var loadedAny = false
        for (idx, item) in items.enumerated() {
            do {
                if let data = try await item.loadTransferable(type: Data.self) {
                    let suffix = items.count > 1 ? " #\(idx + 1)" : ""
                    let saved = try CustomMediaManager.saveMediaData(data, suggestedName: "相簿媒體\(suffix)")
                    store.addCustomMedia(saved, selectImmediately: !settings.customMediaShuffleEnabled)
                    loadedAny = true
                }
            } catch {
                mediaErrorMessage = "無法載入選取的圖片：\(error.localizedDescription)"
            }
        }
        if loadedAny {
            mediaErrorMessage = nil
        }
        pickedPhotoItems = []
    }

    private func themeNameShort(_ theme: WarningTheme) -> String {
        switch theme {
        case .clinicalAudit: return "自我審問"
        case .surveillance: return "監視紀錄"
        case .tacticalStealth: return "深色潛行"
        case .customMedia: return "自訂圖片/GIF"
        case .redAlert: return "核廠警示(極端)"
        }
    }

    private func themePreviewColor(_ theme: WarningTheme) -> Color {
        switch theme {
        case .clinicalAudit: return Color(red: 0.14, green: 0.16, blue: 0.20)
        case .surveillance: return Color(red: 0.08, green: 0.22, blue: 0.16)
        case .tacticalStealth: return Color(red: 0.18, green: 0.14, blue: 0.28)
        case .customMedia: return Color(red: 0.12, green: 0.34, blue: 0.42)
        case .redAlert: return IndustrialTheme.alertCrimson
        }
    }
}
