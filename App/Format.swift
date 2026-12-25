import Foundation

enum Yen {
    private static let f: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f
    }()

    /// 1円未満は小数1桁（使い始めは数十銭の呼び出しが多いので）
    static func text(_ v: Double) -> String {
        if v > 0 && v < 10 { return String(format: "%.1f", v) }
        return f.string(from: NSNumber(value: v.rounded())) ?? "0"
    }

    static let month: DateFormatter = {
        let d = DateFormatter()
        d.locale = Locale(identifier: "ja_JP")
        d.dateFormat = "yyyy年M月"
        return d
    }()
}

enum USD {
    static func text(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: v < 0.1 ? "%.3g" : "%.2f", v).replacingOccurrences(of: #"0+$"#, with: "", options: .regularExpression)
    }
}
