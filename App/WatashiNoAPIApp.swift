import SeriesShared
import SwiftUI
import WatashiUI

@main
struct WatashiNoAPIApp: App {
    @State private var model = APIModel()
    @Environment(\.scenePhase) private var phase

    init() { SeriesLog.start() }

    var body: some Scene {
        WindowGroup {
            HomeView(model: model)
                .preferredColorScheme(.light)
                .background(WColor.paper)
                .foregroundStyle(WColor.ink)
                // ほかのアプリで使った分を、開くたびに読み直す
                .onChange(of: phase, initial: true) { _, p in
                    if p == .active {
                        model.reload()
                        Task { await model.checkKeys(); await model.scheduleRenewal() }
                    }
                    if p == .active { SeriesLog.phase(active: true) } else if p == .background { SeriesLog.phase(active: false) }
                }
                .onAppear { SeriesLog.screen("home") }
        }
    }
}
