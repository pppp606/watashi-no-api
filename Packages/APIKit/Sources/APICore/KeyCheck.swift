import Foundation
import SeriesShared

/// キーの接続テスト：各社のモデル一覧を取り、使えるモデルの数を返す（費用はかからない）
public enum KeyCheck {
    public enum Provider: String, CaseIterable, Sendable, Identifiable {
        case anthropic, openAI, gemini
        public var id: String { rawValue }
        public var label: String {
            switch self { case .anthropic: "Anthropic"; case .openAI: "OpenAI"; case .gemini: "Gemini" }
        }
        /// SeriesShared.keyAccount に渡す名前
        public var account: String { rawValue }
    }

    public enum CheckError: Error, LocalizedError, Equatable {
        /// 状態コードと、各社が返した説明文
        case http(Int, String? = nil)
        case invalid
        public var errorDescription: String? {
            switch self {
            case .http(let c, let m): (isRejected ? "キーが使えません（\(c)）" : "接続できません（\(c)）") + (m.map { "：\($0)" } ?? "")
            case .invalid: "応答を読み取れません"
            }
        }
        /// キーを拒まれた。Gemini は正しくないキーに 400 を返す
        public var isRejected: Bool {
            guard case .http(let c, let m) = self else { return false }
            return c == 401 || c == 403 || (c == 400 && m?.lowercased().contains("api key") == true)
        }
        /// ログに書く短い語（説明文そのものは書かない）
        public var reason: String {
            guard case .http(_, let m) = self else { return "none" }
            return SeriesKeyRejection.reason(m)
        }
        public var status: Int? { if case .http(let c, _) = self { c } else { nil } }
    }

    static func request(_ p: Provider, key: String) -> URLRequest {
        let url = switch p {
        case .anthropic: "https://api.anthropic.com/v1/models?limit=1000"
        case .openAI: "https://api.openai.com/v1/models"
        case .gemini: "https://generativelanguage.googleapis.com/v1beta/models?pageSize=1000"
        }
        var r = URLRequest(url: URL(string: url)!, timeoutInterval: 20)
        switch p {
        case .anthropic:
            r.setValue(key, forHTTPHeaderField: "x-api-key")
            r.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        case .openAI:
            r.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        case .gemini:
            // キーは URL に入れず、ヘッダーで送る
            r.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        }
        r.setValue("watashi-no-api/0.1 (personal; iOS)", forHTTPHeaderField: "User-Agent")
        return r
    }

    static func count(_ data: Data) throws -> Int {
        // Anthropic・OpenAI は data、Gemini は models に一覧が入る
        guard let o = try JSONSerialization.jsonObject(with: data) as? [String: Any], let a = (o["data"] ?? o["models"]) as? [Any] else { throw CheckError.invalid }
        return a.count
    }

    /// エラーの応答の説明文。3社とも error.message に入る
    static func message(_ data: Data) -> String? {
        guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let m = (o["error"] as? [String: Any])?["message"] as? String, !m.isEmpty else { return nil }
        return String(m.prefix(200))
    }

    public static func modelCount(_ p: Provider, key: String) async throws -> Int {
        let (data, resp) = try await URLSession.shared.data(for: request(p, key: key))
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw CheckError.http(code, message(data)) }
        return try count(data)
    }
}
