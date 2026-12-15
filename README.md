# Phonebia — Cinema Darkroom & Focus Guardian (iOS)

> **把克制手機成癮的過程，拍成一部值得珍藏的每日膠捲電影。**

Phonebia 是一款結合 **iOS Screen Time (FamilyControls / ManagedSettings / DeviceActivity)**、**AlarmKit (iOS 26)**、**Safari Web Extension** 與 **Cinema Darkroom（暗房盲盒海報收藏系統）** 的專注防線 App。

---

## 核心架構與功能亮點（Phase 7 / Cinema Darkroom Gacha Edition）

### 1. 片場首頁 Studio（`CinemaStudioHomeView`）
- **人生膠捲進度盤（Reel of Life）**：即時呈現當日 `Shot 1...N` 開拍專注狀態、累積曝光分鐘與防線運作狀態。
- **即刻開拍計時與自訂影片配樂**：支援 15–120 分鐘深度對焦、Live Activity 鎖屏即時動態島卡片與小工具顯示。
- **暗房提示**：21:30 尚未沖洗今晚海報時，推播溫和的「暗房洗片提醒」；若曾開啟自訂學習跳轉並成功回防，計入等價曝光時間。

### 2. L0–L4 分級防線（`DefenseStudioView` & `CinemaBreachOverlayView`）
- **L0 / L1（15–60 秒猶豫期）**：優雅過場提醒與認知喚醒。
- **L2（2 分鐘破戒）**：顯示自選學習抽認卡（MedNote / Anki / RemNote / Notion 等外部或本機多來源匯入），將衝動導流至學習，完成導流後可額外獲得 **等價曝光 +15 分鐘** 與雙倍贖回加成。
- **L3（10 分鐘超時）**：顯示自訂大字報警示（`warningHeadline`）、實時音壓視覺化與專屬配音提醒，可選開啟獨立的 **自訂媒體背景** 與 **極限全紅警戒濾鏡**（兩者互不衝突、可同時疊加）。
- **L4（選擇性終極警戒）**：AlarmKit / AVAudioEngine + Haptics 強警報，搭配 `CalmAftermathView` 冷靜餘韻收尾頁，引導關閉分心 App 或申請無聲緊急通行（`EmergencyPassView`）。
- **NG 扣押與跨夜重置**：當日超時違規會扣押當晚海報（`NG` 狀態），隔日午夜 `00:00` 後自動解除封條（`isTonightPosterCurrentlySeized`），避免過去違規卡死新一天的暗房洗片。

### 3. 暗房盲盒洗片系統（`FestivalGalleryView` & `PosterCanvasView`）
- **廢除手動挑選，擁抱每日 1-of-1 盲盒驚喜**：移除過去容易「一天內洗到重複感、提前劇透排版」的手動風格／版型選單。每天在未洗片前僅顯示「暗房顯影盤（Sealed Darkroom Tray）」與依今日專注即時試算的 **四階稀有度機率條**，洗出即鎖定當日 **唯一海報（1-of-1 Print）**。
- **五大攝影美學主題（Situational + Random Pool）**：
  1. **Dawn Study (`dawn_study`)** — 晨光與書房・柯達暖金紀實
  2. **Midnight Neon (`midnight_neon`)** — 凌晨守夜人・冷青電影霓虹
  3. **Nordic Silence (`nordic_silence`)** — 北歐詩意霧嵐・極簡灰藍
  4. **Nouvelle Vague (`nouvelle_vague`)** — 左岸新浪潮・銀鹽高反差黑白
  5. **Cosmic Mythos (`cosmic_mythos`)** — 星際底片神話・Imax 特展光影
- **四階稀有度與保底機制（`ED. I` – `ED. IV`）**：
  - `ED. I Archive 35mm`（35mm 典藏）：經典素雅全幅無框攝影明信片（Criterion / Anamorphic）。
  - `ED. II Silver Print`（銀鹽手洗）：解鎖藝廊白框 / 智慧直書側欄（>7 字或含 ASCII 自動轉優雅橫排）。
  - `ED. III Festival Select`（影展競賽）：解鎖雙桂冠金印、暗房壓紋票根排版與 **Metal 局部燙金反光**。
  - `ED. IV Palme d'Or`（金棕櫚特映）：70mm 鎮館孤本專屬流動金箔 Shader、流水編號與封蠟認證，並隨連續未中獎天數觸發保底加權。
- **詩意非重複片名引擎**：依主題 × 原畫意境 × 今日專注戰果雙層組合 600+ 語意標題與 30 天去重歷史。
- **遠端 500+ 海報圖庫 CDN（`LucasLee0327/Phonebia-posters`）**：
  - 內建 15 張離線原畫確保零網路環境仍可洗片。
  - App 啟動及暗房手動同步時，透過 `RemotePosterAtlasService` 自公開倉庫拉取最新 `manifest.json` 與漸進式原畫並快取於本機，目前已完成 **Season 1（27 張去重 AI 原創原畫）** 並建有 **500 張擴充 Prompt 矩陣** 持續更新。
- **年度片單回顧（Year in Review）**：於每年 12 月自動呈現年度回顧入口卡片，平時保持畫廊視覺純淨。

### 4. 個人行為洞察與 Safari 防線
- **個人洞察頁（`PersonalProfileInsightsView`）**：顯示高風險觸發時段熱圖、衝動導流漏斗、誠實飄移分析、專注生理時鐘（Chronotype）與學習紅利統計，圖鑑進度即時對齊雲端總收錄數。
- **Safari 瀏覽器防線（`PhonebiaSafariExtension`）**：在手機 Safari 攔截自訂分心網域，完整對齊 `CinemaTheme` 黑曜石與柯達金視覺語彙，支援一鍵跳回 Phonebia 警報頁或申請緊急通行。

---

## 專案結構

```text
Phonebia/
├── App/                  # AppRouter（4 Tabs）、PhonebiaApp 生命週期與深層連結
├── DesignSystem/         # CinemaTheme（Obsidian / Kodak Gold / Safelight Red）與共用元件
├── Models/               # AlarmSettings、BreachModels、CinemaArchiveModels、FlashcardModels...
├── Services/             # PhonebiaStore、PosterEngine、RemotePosterAtlasService、BehaviorAnalyticsEngine、NotificationService...
├── Shaders/              # FilmBurn.metal（片焚轉場與金棕櫚 goldFoilShimmer Shader）
├── Views/
│   ├── Studio/           # CinemaStudioHomeView、AlarmStudioView、VoiceRecorderSheet
│   ├── Defense/          # DefenseStudioView（防線規則、Safari、學習 App 導流設定）
│   ├── Alarm/            # CinemaBreachOverlayView、CalmAftermathView、EmergencyPassView...
│   ├── Archive/          # FestivalGalleryView、PosterCanvasView、PosterDetailView、YearInReviewView
│   ├── Profile/          # PersonalProfileInsightsView、CinemaSettingsSheet
│   └── Rules/            # QuickLockSheet、ScheduleEditorSheet、AddAppSheet、AddWebsiteSheet
├── PhonebiaWidgets/      # 桌面小工具與 Live Activity 動態島卡片
├── PhonebiaSafariExtension/ # iOS Safari 網頁封鎖擴充套件與 Popup
├── PhonebiaTests/        # Phase 2–7 單元測試套件
└── project.yml           # XcodeGen 專案設定檔（iOS 18.0+, Swift 5）
```

---

## 開發、測試與建置（CI / Xcode）

本專案使用 **XcodeGen** 管理 `.xcodeproj`，並透過 **GitHub Actions (`macos-latest` / Xcode 26)** 自動執行編譯與單元測試：

```bash
xcodegen generate
xcodebuild test -project Phonebia.xcodeproj -scheme PhonebiaTests -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```

- **遠端海報圖庫倉庫**：[LucasLee0327/Phonebia-posters](https://github.com/LucasLee0327/Phonebia-posters)
- **隱私聲明**：所有 Screen Time、錄音、自訂背景與使用紀錄皆僅儲存於使用者裝置本機及私人 App Group 容器，不上傳任何個人行為資料。
