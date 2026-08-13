import SwiftUI

struct SafetyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Safety & account warning")
                    .font(.largeTitle.weight(.semibold))

                GroupBox("What this app changes") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("• Your Star Rail shortcut inside the selected CrossOver bottle")
                        Text("• The bottle graphics setting used for this DX11 + D3DMetal setup")
                        Text("• A few Star Rail launch-related registry values")
                        Text("• A temporary 15-second launch helper that runs only when you press Prepare Launch")
                        Text("• A Kaiozen-managed copy of Jadeite in your Application Support folder")
                        Text("• The FPS value only if you choose the optional 120 FPS feature")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                GroupBox("What it does not do") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("• It does not install Star Rail or HoYoPlay for you.")
                        Text("• It does not turn off your Wi-Fi or internet connection.")
                        Text("• It does not keep a background Star Rail watcher running.")
                        Text("• It does not make this setup officially supported by HoYoverse or CodeWeavers.")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                GroupBox("Account risk") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("This is an unofficial community tool. Using compatibility workarounds, Jadeite, or the optional 120 FPS change may carry account risk.")
                        Text("Important: just because a tool or workaround does not seem to be an enforcement priority right now does NOT mean it is allowed, safe, or impossible to ban for later. Rules and enforcement can change at any time.")
                            .fontWeight(.semibold)
                        Text("HoYoverse has published rules against certain unauthorized third-party tools and says violations can lead to account penalties, including suspension or permanent bans. There is no zero-risk guarantee here. Use this project only if you accept that risk.")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(maxWidth: 760, alignment: .leading)
            .padding(28)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Safety")
    }
}
