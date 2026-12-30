import Foundation
import Testing
@testable import APICore
@testable import SeriesShared

@Suite struct CostTests {
    let s = SeriesSettings()

    /// Opus 5.6：入力（キャッシュ以外）$4、読み出し $0.2、1時間の書き込み $8、出力 $20（100万トークンあたり）、1ドル150円
    @Test func opusCostWithCache() {
        let u = SeriesUsage(at: Date(), app: "私のラン", model: "claude-opus-5-6", input: 10_000, cacheRead: 6_000, cacheWrite: 1_000, output: 500)
        let usd = (3_000 * 4.0 + 6_000 * 0.2 + 1_000 * 8.0 + 500 * 20.0) / 1_000_000
        #expect(abs(s.costYen(u)! - usd * 150) < 1e-9)
    }

    /// 日付付きのIDは頭の一致で、いちばん長いもの（mini）を使う
    @Test func longestPrefix() {
        #expect(s.price(for: "gpt-5.4-mini-2026-03-17") == SeriesSettings.defaultPrices["gpt-5.4-mini"])
        #expect(s.price(for: "gpt-5.4-2026-03-05") == SeriesSettings.defaultPrices["gpt-5.4"])
        #expect(s.price(for: "unknown-model") == nil)
        #expect(s.price(for: "gemini-3.1-flash-lite-001") == SeriesSettings.defaultPrices["gemini-3.1-flash-lite"])
    }

    @Test func summaries() {
        let cal = Calendar(identifier: .gregorian)
        let dec = cal.date(from: DateComponents(year: 2026, month: 12, day: 20))!
        let nov = cal.date(from: DateComponents(year: 2026, month: 11, day: 3))!
        let us = [
            SeriesUsage(at: dec, app: "私のラン", model: "gpt-5.4-2026-03-05", input: 1_000_000, output: 0),     // 2.5ドル = 375円
            SeriesUsage(at: dec, app: "私の山", model: "claude-haiku-5-5", input: 1_000_000, output: 0),       // 0.1ドル = 15円
            SeriesUsage(at: nov, app: "私のラン", model: "mystery", input: 5, output: 5),
        ]
        let apps = CostSummary.byApp(us, s)
        #expect(apps.map(\.name) == ["私のラン", "私の山"] && abs(apps[0].yen - 375) < 1e-9 && apps[0].unpriced == 1 && apps[0].calls == 2)
        #expect(CostSummary.byModel(us, s).first?.name == "gpt-5.4")
        let months = CostSummary.byMonth(us, s, calendar: cal)
        #expect(months.count == 2 && abs(months[0].yen - 390) < 1e-9)
        #expect(SeriesBudget.month(us, containing: dec, calendar: cal).count == 2)
    }

    @Test func logAndBudgetInDirectory() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("series-\(UUID())")
        defer { try? FileManager.default.removeItem(at: dir) }
        let now = Date()
        SeriesUsageLog.append(SeriesUsage(at: now, app: "私のラン", model: "gpt-5.4", input: 1_000_000, output: 0), in: dir)
        SeriesUsageLog.append(SeriesUsage(at: now, app: "私のラン", model: "gpt-5.4", input: 1_000_000, output: 0), in: dir)
        SeriesUsageLog.append(SeriesUsage(at: now, app: "私の山", model: "gpt-5.4", input: 1_000_000, output: 0), in: dir)
        #expect(SeriesUsageLog.load(in: dir).count == 3)
        #expect(abs(SeriesBudget.spentYen(now: now, in: dir) - 1125) < 1e-6)
        #expect(!SeriesBudget.isOver(now: now, in: dir))   // 上限なし
        var st = SeriesSettings.load(in: dir); st.monthlyLimitYen = 1000
        try st.save(in: dir)
        #expect(SeriesBudget.isOver(now: now, in: dir))
        // 保存した表に足りない既定の単価は読むときに足す
        st.prices = ["gpt-5.4": SeriesSettings.defaultPrices["gpt-5.4"]!]; try st.save(in: dir)
        #expect(SeriesSettings.load(in: dir).prices.count == SeriesSettings.defaultPrices.count)
    }

    @Test func modelNames() {
        #expect(CostSummary.modelName("gpt-5.4-2026-03-05") == "gpt-5.4")
        #expect(CostSummary.modelName("claude-opus-5-6") == "claude-opus-5-6")
        #expect(CostSummary.modelName("claude-x-20260101") == "claude-x")
    }

    @Test func keyRenewal() {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        func d(_ m: Int, _ day: Int, _ h: Int) -> Date { cal.date(from: DateComponents(year: m == 12 ? 2026 : 2027, month: m, day: day, hour: h))! }
        let saved = d(12, 29, 23)
        #expect(KeyRenewal.remainingDays(savedAt: saved, now: saved, calendar: cal) == 30)
        #expect(!KeyRenewal.isDue(savedAt: saved, now: d(1, 22, 23), calendar: cal))
        #expect(KeyRenewal.isDue(savedAt: saved, now: d(1, 23, 0), calendar: cal))
        #expect(KeyRenewal.noticeDate(savedAt: saved, calendar: cal) == d(1, 23, 9))
        #expect(KeyRenewal.label(remaining: KeyRenewal.remainingDays(savedAt: saved, now: d(1, 23, 9), calendar: cal)) == "残り5日")
        #expect(KeyRenewal.label(remaining: 0) == "今日まで" && KeyRenewal.label(remaining: -1) == "30日を過ぎています")
        #expect(KeyCheck.Provider.allCases.filter(KeyRenewal.applies) == [.anthropic])
    }

    @Test func keyRejection() {
        let body = Data(#"{"type":"error","error":{"type":"authentication_error","message":"invalid x-api-key"}}"#.utf8)
        let e = KeyCheck.CheckError.http(401, KeyCheck.message(body))
        #expect(e.isRejected && e.reason == "invalid" && e.errorDescription == "キーが使えません（401）：invalid x-api-key")
        #expect(KeyCheck.CheckError.http(400, "API key not valid.").isRejected)
        #expect(!KeyCheck.CheckError.http(500).isRejected && !KeyCheck.CheckError.http(400, "bad page").isRejected)
        #expect(KeyCheck.message(Data("x".utf8)) == nil)
    }

    @Test func keyCheckRequest() throws {
        let a = KeyCheck.request(.anthropic, key: "k")
        #expect(a.value(forHTTPHeaderField: "x-api-key") == "k" && a.value(forHTTPHeaderField: "Authorization") == nil)
        let o = KeyCheck.request(.openAI, key: "k")
        #expect(o.value(forHTTPHeaderField: "Authorization") == "Bearer k")
        #expect(try KeyCheck.count(Data(#"{"data":[{},{}]}"#.utf8)) == 2)
        let g = KeyCheck.request(.gemini, key: "k")
        #expect(g.value(forHTTPHeaderField: "x-goog-api-key") == "k" && g.url?.query?.contains("key=") == false)
        #expect(try KeyCheck.count(Data(#"{"models":[{},{},{}]}"#.utf8)) == 3)
        #expect(SeriesShared.keyAccount(KeyCheck.Provider.gemini.account) == "apiKey.gemini")
    }
}
