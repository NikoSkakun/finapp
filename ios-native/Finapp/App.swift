import SwiftUI

@main
struct FinappApp: App {
    @StateObject private var app = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .tint(Color(argb: kSeedColorARGB))
        }
    }
}
