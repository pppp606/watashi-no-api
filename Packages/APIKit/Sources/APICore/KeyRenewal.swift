import Foundation

/// キーの更新の知らせ。キー自体から期限は分からないので、保存した日から30日で切れるものとして数える
public enum KeyRenewal {
    public static let lifetimeDays = 30
    public static let noticeDays = 25
    /// 知らせる時刻（時）
    public static let noticeHour = 9

    /// 30日のキーを使うのは Anthropic だけ（OpenAI は期限なしにもでき、Gemini は自動では切れない）
    public static func applies(to p: KeyCheck.Provider) -> Bool { p == .anthropic }

    /// 残りの日数（暦の日で数える。0は今日まで、負は過ぎた日数）
    public static func remainingDays(savedAt: Date, now: Date = Date(), calendar: Calendar = .current) -> Int {
        let d = calendar.dateComponents([.day], from: calendar.startOfDay(for: savedAt), to: calendar.startOfDay(for: now)).day ?? 0
        return lifetimeDays - d
    }

    /// 更新を促す時か
    public static func isDue(savedAt: Date, now: Date = Date(), calendar: Calendar = .current) -> Bool {
        remainingDays(savedAt: savedAt, now: now, calendar: calendar) <= lifetimeDays - noticeDays
    }

    /// 通知を出す日時（保存した日の25日後の朝）
    public static func noticeDate(savedAt: Date, calendar: Calendar = .current) -> Date {
        let day = calendar.date(byAdding: .day, value: noticeDays, to: calendar.startOfDay(for: savedAt))!
        return calendar.date(bySettingHour: noticeHour, minute: 0, second: 0, of: day)!
    }

    public static func label(remaining: Int) -> String {
        remaining > 0 ? "残り\(remaining)日" : remaining == 0 ? "今日まで" : "\(lifetimeDays)日を過ぎています"
    }
}
