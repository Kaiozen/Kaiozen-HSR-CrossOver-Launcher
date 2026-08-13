import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        NavigationSplitView {
            List(AppModel.Page.allCases, selection: $model.selectedPage) { page in
                Label(page.rawValue, systemImage: page.symbol).tag(page)
            }
            .navigationSplitViewColumnWidth(min: 170, ideal: 190)
        } detail: {
            switch model.selectedPage ?? .home {
            case .home: HomeView()
            case .safety: SafetyView()
            case .about: AboutView()
            }
        }
        .alert("Kaiozen", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { model.errorMessage = nil }
        } message: { Text(model.errorMessage ?? "") }
        .alert("Done", isPresented: Binding(
            get: { model.successMessage != nil },
            set: { if !$0 { model.successMessage = nil } }
        )) {
            Button("OK") { model.successMessage = nil }
        } message: { Text(model.successMessage ?? "") }
    }
}
