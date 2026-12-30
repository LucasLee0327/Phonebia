import WebKit
import XCTest
@testable import Phonebia

/// 網站封鎖頁的標語不能每次輪詢就換一句。
@MainActor
final class WebShieldTests: XCTestCase {
    private func extensionResource(_ name: String) throws -> URL {
        let plugIns = try XCTUnwrap(Bundle.main.builtInPlugInsURL)
        return plugIns.appendingPathComponent("PhonebiaSafariExtension.appex/\(name)")
    }

    func testBlockedPageKeepsOneQuote() async throws {
        let script = try String(contentsOf: extensionResource("content.js"), encoding: .utf8)
        let web = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        web.loadHTMLString("<body>feed</body>", baseURL: URL(string: "https://x.com/"))
        for _ in 0..<50 where web.isLoading { try await Task.sleep(for: .milliseconds(100)) }

        _ = try await web.evaluateJavaScript("""
        window.browser = {
          storage: { local: { set: async () => {}, get: async () => ({ phonebia_state: {
            autoTriggerAlarm: false, schedules: [], passes: [],
            websites: [{ domain: "x.com", displayName: "X", isEnabled: true, alwaysBlock: true }],
            quotes: Array.from({ length: 50 }, (_, i) => "Q" + i)
          } }) } }
        };
        true
        """)
        _ = try await web.evaluateJavaScript(script + "\n;true")

        let probe = "document.querySelector('[id$=web-shield-root]')?.shadowRoot?.querySelector('h1')?.textContent ?? ''"
        var quotes: Set<String> = []
        for _ in 0..<4 {
            try await Task.sleep(for: .seconds(2))
            let value = try await web.evaluateJavaScript(probe)
            let result = try XCTUnwrap(value as? String)
            quotes.insert(result)
            // 模擬網頁自己重畫，把封鎖畫面清掉
            _ = try await web.evaluateJavaScript("document.querySelector('[id$=web-shield-root]')?.remove(); true")
        }
        XCTAssertEqual(quotes.count, 1, "封鎖畫面被清掉再補上時，標語不能一直換：\(quotes)")
        XCTAssertNotEqual(quotes.first, "")
    }
}
