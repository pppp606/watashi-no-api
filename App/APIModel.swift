import APICore
import Foundation
import Observation
import SeriesShared

/// キー・使用額・単価と上限
@MainActor @Observable
final class APIModel {
    private(set) var settings = SeriesSettings()
    private(set) var usage: [SeriesUsage] = []
    private(set) var hasKey: [KeyCheck.Provider: Bool] = [:]
    /// アプリごとの外部サービスとの連携の状態（各アプリが書く）
    private(set) var links: [String: SeriesLink] = [:]
    /// App Group が使えない（署名の設定がない）とき
    private(set) var containerMissing = false
    let keychain = SeriesKeychain()

    init() { reload() }

    var thisMonth: [SeriesUsage] { SeriesBudget.month(usage, containing: Date()) }
    var spentYen: Double { CostSummary.total(thisMonth, settings) }

    func reload() {
        containerMissing = SeriesShared.container == nil
        settings = SeriesSettings.load()
        usage = SeriesUsageLog.load()
        links = Dictionary(uniqueKeysWithValues: SeriesLink.clients.compactMap { c in SeriesLink.load(c.app).map { (c.app, $0) } })
        for p in KeyCheck.Provider.allCases {
            hasKey[p] = ((try? keychain.read(SeriesShared.keyAccount(p.account))) ?? nil)?.isEmpty == false
        }
    }

    func key(_ p: KeyCheck.Provider) -> String? { (try? keychain.read(SeriesShared.keyAccount(p.account))) ?? nil }

    func saveKey(_ p: KeyCheck.Provider, _ value: String) throws {
        try keychain.write(SeriesShared.keyAccount(p.account), value: value.trimmingCharacters(in: .whitespacesAndNewlines))
        reload()
    }

    func deleteKey(_ p: KeyCheck.Provider) throws {
        try keychain.delete(SeriesShared.keyAccount(p.account))
        reload()
    }

    func update(_ change: (inout SeriesSettings) -> Void) {
        var s = settings
        change(&s)
        do { try s.save() } catch { SeriesLog.error("settings.save", error) }
        settings = s
    }
}
