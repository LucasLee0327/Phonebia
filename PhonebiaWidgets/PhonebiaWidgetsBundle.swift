import SwiftUI
import WidgetKit

@main
struct PhonebiaWidgetsBundle: WidgetBundle {
    @WidgetBundleBuilder
    var body: some Widget {
        ReelOfLifeWidget()
        ActionShutterControlWidget()
        #if canImport(ActivityKit)
        FilmingLiveActivity()
        #endif
    }
}

struct ActionShutterControlWidget: ControlWidget {
    static let kind = "com.phonebia.app.widgets.action-shutter"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: StartFilmingControlIntent()) {
                Label("開拍 25m", systemImage: "camera.shutter.button.fill")
            }
        }
        .displayName("一鍵開拍鏡頭")
        .description("從控制中心直接啟動 25 分鐘 35mm 專注開拍與動態島倒數。")
    }
}
