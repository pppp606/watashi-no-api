import APICore
import Foundation
import Observation
import SeriesShared
import UserNotifications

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
    /// 保存したキーを自動で確かめた結果
    enum KeyState: Equatable { case checking, ok, rejected(String), unreachable }
    private(set) var keyState: [KeyCheck.Provider: KeyState] = [:]
    /// キーを保存した日時（キーチェーンの更新日時）
    private(set) var keySavedAt: [KeyCheck.Provider: Date] = [:]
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
            keySavedAt[p] = hasKey[p] == true ? keychain.savedAt(SeriesShared.keyAccount(p.account)) : nil
            if hasKey[p] != true { keyState[p] = nil }
        }
    }

    // MARK: キーの確認と更新の知らせ

    /// 開いたときに、保存してあるキーが使えるかを確かめる（モデルの一覧を取るだけで費用はかからない）
    func checkKeys() async {
        await withTaskGroup(of: Void.self) { g in
            for p in KeyCheck.Provider.allCases where hasKey[p] == true { g.addTask { await self.check(p) } }
        }
    }

    func check(_ p: KeyCheck.Provider) async {
        guard let k = key(p) else { return }
        if keyState[p] == nil { keyState[p] = .checking }
        let started = Date()
        let state: KeyState
        var log: [String: SeriesLogValue] = ["provider": .tag(p.rawValue)]
        do {
            _ = try await KeyCheck.modelCount(p, key: k)
            state = .ok
            log["result"] = "ok"
        } catch {
            let e = error as? KeyCheck.CheckError
            state = e?.isRejected == true ? .rejected(error.localizedDescription) : .unreachable
            log["result"] = .tag(of: SeriesLog.kind(of: error))
            if let e { log["reason"] = .tag(of: e.reason); if let s = e.status { log["status"] = .int(s) } }
        }
        log["sec"] = .num(Date().timeIntervalSince(started))
        SeriesLog.event("key.check", log)
        // 待っている間にキーが替わっていたら捨てる
        if key(p) == k { keyState[p] = state }
    }

    /// 更新までの残り日数。対象でないとき・保存した日が分からないときは nil。30日を過ぎても使えているキーは期限がないと見なす
    func remainingDays(_ p: KeyCheck.Provider) -> Int? {
        guard KeyRenewal.applies(to: p), let at = keySavedAt[p] else { return nil }
        if case .rejected = keyState[p] { return nil }
        let n = KeyRenewal.remainingDays(savedAt: at)
        return n < 0 && keyState[p] == .ok ? nil : n
    }

    /// 更新の通知を、いまのキーの保存日に合わせて入れ直す
    func scheduleRenewal() async {
        let center = UNUserNotificationCenter.current()
        for p in KeyCheck.Provider.allCases where KeyRenewal.applies(to: p) {
            let id = "key.renew.\(p.rawValue)"
            guard let at = keySavedAt[p] else { center.removePendingNotificationRequests(withIdentifiers: [id]); continue }
            let date = KeyRenewal.noticeDate(savedAt: at)
            guard date > Date() else { continue }
            guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else {
                SeriesLog.event("key.notice", ["result": "denied"])
                return
            }
            let c = UNMutableNotificationContent()
            c.title = "\(p.label) のキー"
            c.body = KeyRenewal.label(remaining: KeyRenewal.lifetimeDays - KeyRenewal.noticeDays)
            c.sound = .default
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            do {
                try await center.add(UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
                SeriesLog.event("key.notice", ["result": "scheduled", "days": .int(Calendar.current.dateComponents([.day], from: Date(), to: date).day ?? 0)])
            } catch { SeriesLog.error("key.notice", error) }
        }
    }

    func key(_ p: KeyCheck.Provider) -> String? { (try? keychain.read(SeriesShared.keyAccount(p.account))) ?? nil }

    func saveKey(_ p: KeyCheck.Provider, _ value: String) throws {
        let v = value.trimmingCharacters(in: .whitespacesAndNewlines)
        // 同じキーを保存し直しただけなら書かない（保存した日を変えない）
        if key(p) != v {
            try keychain.write(SeriesShared.keyAccount(p.account), value: v)
            keyState[p] = nil
        }
        reload()
        Task { await check(p); await scheduleRenewal() }
    }

    func deleteKey(_ p: KeyCheck.Provider) throws {
        try keychain.delete(SeriesShared.keyAccount(p.account))
        reload()
        Task { await scheduleRenewal() }
    }

    func update(_ change: (inout SeriesSettings) -> Void) {
        var s = settings
        change(&s)
        do { try s.save() } catch { SeriesLog.error("settings.save", error) }
        settings = s
    }
}
