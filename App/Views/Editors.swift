import APICore
import SeriesShared
import SwiftUI
import WatashiUI

/// キーの保存・表示切替・削除・接続テスト
struct KeyEditor: View {
    let model: APIModel
    let provider: KeyCheck.Provider
    @Environment(\.dismiss) private var dismiss
    @State private var input = ""
    @State private var show = false
    @State private var message: String?
    @State private var testing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: WSpace.l) {
                WEyebrow(provider.label)
                WField("APIキー") {
                    HStack {
                        Group {
                            if show { TextField(model.hasKey[provider] == true ? "保存済み" : "", text: $input) }
                            else { SecureField(model.hasKey[provider] == true ? "保存済み" : "", text: $input) }
                        }
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textContentType(.password)
                        Button { reveal() } label: { Image(systemName: show ? "eye.slash" : "eye") }
                            .accessibilityLabel(show ? "APIキーを隠す" : "APIキーを表示")
                            .frame(width: WSpace.tap, height: 30)
                    }
                }
                Button("保存") { save() }.buttonStyle(.wPrimary).disabled(input.trimmingCharacters(in: .whitespaces).isEmpty)
                HStack(spacing: WSpace.s) {
                    Button { Task { await test() } } label: {
                        HStack { if testing { ProgressView() }; Text("接続テスト") }
                    }
                    .buttonStyle(.wSecondary)
                    .disabled(testing || (input.isEmpty && model.hasKey[provider] != true))
                    Button("削除", role: .destructive) { delete() }
                        .buttonStyle(.wSecondary)
                        .disabled(model.hasKey[provider] != true)
                }
                if let message { WNotice(message, symbol: "info.circle") }
            }
            .padding(.top, WSpace.xl)
            .wScreen()
        }
        .presentationDragIndicator(.visible)
    }

    /// 表示に切り替えたとき、入力が空なら保存済みのキーを出す
    private func reveal() {
        show.toggle()
        SeriesLog.tap("key.reveal", ["show": .bool(show)])
        if show, input.isEmpty, let k = model.key(provider) { input = k }
    }

    private func save() {
        do {
            try model.saveKey(provider, input)
            SeriesLog.tap("key.save", ["provider": .tag(provider.rawValue)])
            message = "保存しました"
            input = ""
            show = false
        } catch { SeriesLog.error("key.save", error); message = error.localizedDescription }
    }

    private func delete() {
        do {
            try model.deleteKey(provider)
            SeriesLog.tap("key.delete", ["provider": .tag(provider.rawValue)])
            input = ""
            message = "削除しました"
        } catch { SeriesLog.error("key.delete", error); message = error.localizedDescription }
    }

    private func test() async {
        testing = true
        defer { testing = false }
        let key = input.isEmpty ? (model.key(provider) ?? "") : input.trimmingCharacters(in: .whitespacesAndNewlines)
        SeriesLog.tap("key.test", ["provider": .tag(provider.rawValue)])
        let started = Date()
        do {
            let n = try await KeyCheck.modelCount(provider, key: key)
            SeriesLog.event("key.test", ["provider": .tag(provider.rawValue), "result": "ok", "models": .int(n), "sec": .num(Date().timeIntervalSince(started))])
            message = "OK（\(n)モデル）"
        } catch {
            SeriesLog.event("key.test", ["provider": .tag(provider.rawValue), "result": .tag(of: SeriesLog.kind(of: error)), "reason": .tag(of: (error as? KeyCheck.CheckError)?.reason ?? "none"), "sec": .num(Date().timeIntervalSince(started))])
            message = error.localizedDescription
        }
    }
}

/// 月の上限と為替
struct LimitEditor: View {
    let model: APIModel
    @Environment(\.dismiss) private var dismiss
    @State private var limit = ""
    @State private var rate = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: WSpace.l) {
                WField("月の上限（円）") { TextField("なし", text: $limit).keyboardType(.numberPad) }
                WField("1ドル（円）") { TextField("", text: $rate).keyboardType(.decimalPad) }
                Button("保存") { save() }.buttonStyle(.wPrimary).disabled(Double(rate) == nil)
            }
            .padding(.top, WSpace.xl)
            .wScreen()
        }
        .onAppear {
            limit = model.settings.monthlyLimitYen.map { String(Int($0)) } ?? ""
            rate = Yen.text(model.settings.yenPerUSD)
        }
        .presentationDragIndicator(.visible)
    }

    private func save() {
        SeriesLog.tap("limit.save", ["hasLimit": .bool(Double(limit.trimmingCharacters(in: .whitespaces)).map { $0 > 0 } ?? false)])
        model.update {
            $0.monthlyLimitYen = Double(limit.trimmingCharacters(in: .whitespaces)).flatMap { $0 > 0 ? $0 : nil }
            if let r = Double(rate), r > 0 { $0.yenPerUSD = r }
        }
        dismiss()
    }
}

/// 単価（100万トークンあたりのドル）。モデルIDの頭の文字列で引く
struct PriceEditor: View {
    let model: APIModel
    let key: String?
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var input = ""
    @State private var read = ""
    @State private var write = ""
    @State private var output = ""

    private var valid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && [input, read, write, output].allSatisfy { Double($0) != nil }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: WSpace.l) {
                WField("モデル") {
                    TextField("", text: $name).textInputAutocapitalization(.never).autocorrectionDisabled()
                }
                HStack(spacing: WSpace.m) {
                    WField("入力") { TextField("", text: $input).keyboardType(.decimalPad) }
                    WField("出力") { TextField("", text: $output).keyboardType(.decimalPad) }
                }
                HStack(spacing: WSpace.m) {
                    WField("読み出し") { TextField("", text: $read).keyboardType(.decimalPad) }
                    WField("書き込み") { TextField("", text: $write).keyboardType(.decimalPad) }
                }
                Button("保存") { save() }.buttonStyle(.wPrimary).disabled(!valid)
            }
            .padding(.top, WSpace.xl)
            .wScreen()
        }
        .onAppear {
            guard let key, let p = model.settings.prices[key] else { return }
            name = key
            input = USD.text(p.input); read = USD.text(p.cacheRead); write = USD.text(p.cacheWrite); output = USD.text(p.output)
        }
        .presentationDragIndicator(.visible)
    }

    private func save() {
        guard let i = Double(input), let r = Double(read), let w = Double(write), let o = Double(output) else { return }
        let n = name.trimmingCharacters(in: .whitespaces)
        SeriesLog.tap("price.save", ["new": .bool(key == nil)])
        model.update {
            if let key, key != n { $0.prices[key] = nil }
            $0.prices[n] = SeriesPrice(input: i, cacheRead: r, cacheWrite: w, output: o)
        }
        dismiss()
    }
}
