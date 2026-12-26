import APICore
import SeriesShared
import SwiftUI
import WatashiUI

/// 1画面：今月の使用額（アプリ別・モデル別）、月ごと、キー、上限、単価、出典
struct HomeView: View {
    let model: APIModel
    @State private var editingKey: KeyCheck.Provider?
    @State private var editingLimit = false
    @State private var editingPrice: PriceTarget?
    @AppStorage("home.pricesOpen") private var pricesOpen = false

    struct PriceTarget: Identifiable { let id: String; let isNew: Bool }

    var body: some View {
        List {
            summary.padding(.top, WSpace.xl).homeRow()
            if model.containerMissing { WNotice("App Group なし", symbol: "exclamationmark.triangle").padding(.bottom, WSpace.m).homeRow() }
            if let limit = model.settings.monthlyLimitYen, model.spentYen >= limit {
                WNotice("今月の上限に達しています", symbol: "exclamationmark.triangle").padding(.bottom, WSpace.m).homeRow()
            }
            lines("アプリ", CostSummary.byApp(model.thisMonth, model.settings))
            lines("モデル", CostSummary.byModel(model.thisMonth, model.settings))
            months

            eyebrow("キー")
            ForEach(KeyCheck.Provider.allCases) { p in
                row(p.label, model.hasKey[p] == true ? "保存済み" : "なし", last: p == KeyCheck.Provider.allCases.last) { editingKey = p }
            }

            eyebrow("上限")
            row("月の上限", model.settings.monthlyLimitYen.map { "\(Yen.text($0))円" } ?? "なし") { editingLimit = true }
            row("1ドル", "\(Yen.text(model.settings.yenPerUSD))円", last: true) { editingLimit = true }

            prices

            VStack(alignment: .leading, spacing: 4) {
                WEyebrow("出典")
                WFineText("単価：Anthropic・OpenAI・Gemini の公開価格（2026-12-25）")
            }
            .padding(.vertical, WSpace.xl)
            .homeRow()
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
        .background(WColor.paper)
        .refreshable { SeriesLog.tap("refresh"); model.reload() }
        .sheet(item: $editingKey) { KeyEditor(model: model, provider: $0) }
        .sheet(isPresented: $editingLimit) { LimitEditor(model: model) }
        .sheet(item: $editingPrice) { PriceEditor(model: model, key: $0.isNew ? nil : $0.id) }
        .onChange(of: editingKey) { _, p in SeriesLog.screen(p.map { "key.\($0.rawValue)" } ?? "home") }
        .onChange(of: editingLimit) { _, v in SeriesLog.screen(v ? "limit" : "home") }
        .onChange(of: editingPrice?.id) { _, v in SeriesLog.screen(v == nil ? "home" : (editingPrice?.isNew == true ? "price.new" : "price")) }
    }

    private var summary: some View {
        WMetricRow([
            WMetric("今月", value: Yen.text(model.spentYen), unit: "円"),
            WMetric("上限", value: model.settings.monthlyLimitYen.map { Yen.text($0) } ?? "なし", unit: model.settings.monthlyLimitYen == nil ? nil : "円"),
            WMetric("回数", value: "\(model.thisMonth.count)", unit: "回"),
        ])
    }

    @ViewBuilder private func lines(_ title: String, _ ls: [CostLine]) -> some View {
        if !ls.isEmpty {
            eyebrow(title)
            ForEach(ls) { l in
                row(l.name, "\(Yen.text(l.yen))円", detail: "\(l.calls)回" + (l.unpriced > 0 ? "・単価なし\(l.unpriced)回" : ""), last: l.id == ls.last?.id)
            }
        }
    }

    @ViewBuilder private var months: some View {
        let ms = CostSummary.byMonth(model.usage, model.settings)
        if ms.count > 1 {
            eyebrow("月ごと")
            ForEach(ms, id: \.month) { m in
                row(Yen.month.string(from: m.month), "\(Yen.text(m.yen))円", last: m.month == ms.last?.month)
            }
        }
    }

    @ViewBuilder private var prices: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) { pricesOpen.toggle() }
            SeriesLog.tap("prices.toggle", ["open": .bool(pricesOpen)])
        } label: {
            HStack(spacing: WSpace.s) {
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                    .rotationEffect(.degrees(pricesOpen ? 90 : 0)).foregroundStyle(WColor.secondary).frame(width: 14)
                Text("単価").font(WFont.label).foregroundStyle(WColor.secondary)
                if !pricesOpen { Text("\(model.settings.prices.count)件").font(WFont.caption) }
                Spacer(minLength: 0)
            }
            .frame(minHeight: WSpace.tap)
            .padding(.top, WSpace.l)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(pricesOpen ? "開いている" : "閉じている")
        .homeRow()
        if pricesOpen {
            let keys = model.settings.prices.keys.sorted()
            ForEach(keys, id: \.self) { k in
                let p = model.settings.prices[k]!
                row(k, "\(USD.text(p.input)) / \(USD.text(p.output))", detail: "読み出し \(USD.text(p.cacheRead))・書き込み \(USD.text(p.cacheWrite))") {
                    editingPrice = PriceTarget(id: k, isNew: false)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) { SeriesLog.tap("price.delete"); model.update { $0.prices[k] = nil } } label: { Image(systemName: "trash") }
                        .accessibilityLabel("削除")
                }
            }
            Button { editingPrice = PriceTarget(id: UUID().uuidString, isNew: true) } label: {
                Image(systemName: "plus").font(.system(size: 17, weight: .semibold))
                    .frame(maxWidth: .infinity, minHeight: WSpace.tap, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("単価を追加")
            .homeRow()
        }
    }

    private func eyebrow(_ t: String) -> some View {
        WEyebrow(t).padding(.top, WSpace.l).padding(.bottom, WSpace.s).homeRow()
    }

    private func row(_ title: String, _ value: String, detail: String? = nil, last: Bool = false, action: (() -> Void)? = nil) -> some View {
        let content = HStack(alignment: .firstTextBaseline, spacing: WSpace.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(WFont.body).lineLimit(1)
                if let detail { Text(detail).font(WFont.caption).foregroundStyle(WColor.secondary).lineLimit(1) }
            }
            Spacer(minLength: WSpace.s)
            Text(value).font(WFont.body.weight(.semibold)).monospacedDigit()
        }
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .contentShape(Rectangle())
        return Group {
            if let action { Button(action: action) { content }.buttonStyle(.plain) } else { content }
        }
        .overlay(alignment: .bottom) { if !last { WRule() } }
        .homeRow()
    }
}

private extension View {
    func homeRow() -> some View {
        listRowInsets(EdgeInsets(top: 0, leading: WSpace.screen, bottom: 0, trailing: WSpace.screen))
            .listRowSeparator(.hidden)
            .listRowBackground(WColor.paper)
    }
}
