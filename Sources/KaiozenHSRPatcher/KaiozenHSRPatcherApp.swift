import SwiftUI

@main
struct KaiozenHSRPatcherApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .frame(minWidth: 840, minHeight: 690)
        }
        .windowResizability(.contentMinSize)
    }
}
