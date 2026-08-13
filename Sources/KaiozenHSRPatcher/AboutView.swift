import SwiftUI
import PatcherCore

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(HSRConstants.appName)
                    .font(.largeTitle.weight(.semibold))
                Text("Version \(HSRConstants.version)")
                    .foregroundStyle(.secondary)

                Text("A small macOS launcher helper for Honkai: Star Rail on CrossOver Preview. It sets up the tested DirectX 11 + D3DMetal launch path, installs Jadeite for you, and includes an optional 120 FPS setting.")
                    .fixedSize(horizontal: false, vertical: true)

                Divider()

                Text("Credits")
                    .font(.title2.weight(.semibold))

                Text("Jadeite by mkrsym1: this app downloads the pinned upstream Jadeite package and keeps its license with the installed files.")
                    .foregroundStyle(.secondary)
                Text("YAAGL and its contributors: public HSR-on-macOS work and launch-flow research helped inform this setup.")
                    .foregroundStyle(.secondary)
                Text("kernel-dev / HonkaiStarRailFPSUnlock and the wider HSR community: public research around the GraphicsSettings_Model FPS setting helped document the 120 FPS method.")
                    .foregroundStyle(.secondary)
                Text("CodeWeavers: CrossOver provides the Windows compatibility layer this launcher is built around.")
                    .foregroundStyle(.secondary)

                Divider()

                Text("Honkai: Star Rail and HoYoPlay are property of HoYoverse. This is an independent community project and is not affiliated with or endorsed by HoYoverse, miHoYo, CodeWeavers, YAAGL, Jadeite, or their authors/contributors.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 760, alignment: .leading)
            .padding(28)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("About")
    }
}
