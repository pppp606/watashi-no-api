import Foundation
import SeriesShared

/// 使用額の集計（アプリ別・モデル別・月別）
public struct CostLine: Identifiable, Equatable, Sendable {
    public var id: String { name }
    public let name: String
    public let yen: Double
    public let calls: Int
    /// 単価の分からない呼び出しがあった（その分は額に入っていない）
    public let unpriced: Int
}

public enum CostSummary {
    /// 日付の付いたモデルID（gpt-5.4-2026-03-05）を、表に出す名前（gpt-5.4）にする
    public static func modelName(_ id: String) -> String {
        guard let r = id.range(of: #"-\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) ?? id.range(of: #"-\d{8}$"#, options: .regularExpression) else { return id }
        return String(id[..<r.lowerBound])
    }

    static func lines(_ usage: [SeriesUsage], _ s: SeriesSettings, key: (SeriesUsage) -> String) -> [CostLine] {
        Dictionary(grouping: usage, by: key).map { name, us in
            let costs = us.map(s.costYen)
            return CostLine(name: name, yen: costs.compactMap { $0 }.reduce(0, +), calls: us.count, unpriced: costs.filter { $0 == nil }.count)
        }
        .sorted { $0.yen != $1.yen ? $0.yen > $1.yen : $0.name < $1.name }
    }

    public static func byApp(_ usage: [SeriesUsage], _ s: SeriesSettings) -> [CostLine] { lines(usage, s) { $0.app } }
    public static func byModel(_ usage: [SeriesUsage], _ s: SeriesSettings) -> [CostLine] { lines(usage, s) { modelName($0.model) } }

    /// 月ごとの合計（新しい順、最大 months か月）。月の初日の日付を返す
    public static func byMonth(_ usage: [SeriesUsage], _ s: SeriesSettings, months: Int = 6, calendar: Calendar = .current) -> [(month: Date, yen: Double)] {
        let groups = Dictionary(grouping: usage) { calendar.date(from: calendar.dateComponents([.year, .month], from: $0.at))! }
        return groups.map { ($0.key, $0.value.compactMap(s.costYen).reduce(0, +)) }
            .sorted { $0.0 > $1.0 }
            .prefix(months).map { (month: $0.0, yen: $0.1) }
    }

    public static func total(_ usage: [SeriesUsage], _ s: SeriesSettings) -> Double { usage.compactMap(s.costYen).reduce(0, +) }
}
