import SwiftUI
import PatcherCore

struct HomeView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                hero
                setupNotice
                if model.isRefreshing && model.snapshot == nil {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Checking your CrossOver setup…")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
                bottlePicker
                readyCheck
                if let snapshot = model.snapshot {
                    StatusCard(
                        title: snapshot.mainPatched ? (snapshot.gameUpdated ? "Run setup again" : "Ready to play") : "Setup status",
                        message: snapshot.message,
                        good: snapshot.mainPatched && !snapshot.gameUpdated
                    )
                    launchCard(snapshot)
                    fpsCard(snapshot)
                }
                DisclosureGroup("What Set Up Game does") {
                    VStack(alignment: .leading, spacing: 9) {
                        Label("Downloads the Jadeite files this setup needs", systemImage: "arrow.down.circle")
                        Label("Checks the downloaded Jadeite files before using them", systemImage: "checkmark.shield")
                        Label("Keeps Jadeite in Kaiozen's Application Support folder", systemImage: "shippingbox")
                        Label("Creates the Star Rail shortcut used for DirectX 11", systemImage: "play.rectangle")
                        Label("Sets the bottle to D3DMetal for this setup", systemImage: "macbook")
                        Label("Applies the small HSR launch fix while the bottle is closed", systemImage: "wrench.and.screwdriver")
                        Label("Adds the 15-second launch helper used by Prepare Launch", systemImage: "network")
                        Label("Does not keep a background game watcher running", systemImage: "hand.raised")
                    }
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
                }
            }
            .frame(maxWidth: 790, alignment: .leading)
            .padding(.horizontal, 28)
            .padding(.top, 24)
            .padding(.bottom, 30)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) { actionBar }
        .overlay { if model.isBusy { BusyOverlay(text: model.progressText) } }
        .navigationTitle("HSR CrossOver Launcher")
        .toolbar {
            ToolbarItem {
                Button { model.refresh() } label: { Label("Refresh", systemImage: "arrow.clockwise") }
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Honkai: Star Rail on CrossOver Preview")
                .font(.largeTitle.weight(.semibold))
            Text("A small launcher helper for running Star Rail with DirectX 11 through D3DMetal. Jadeite is installed for you.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var setupNotice: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Before you start", systemImage: "checklist")
                .font(.headline)
            Text("Install HoYoPlay and Honkai: Star Rail in their own CrossOver bottle first. You do not need to download Jadeite yourself.")
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 5) {
                Text("CrossOver settings:").fontWeight(.medium)
                Text("• Windows 11 bottle")
                Text("• Graphics backend: D3DMetal")
                Text("• High Resolution Mode: On")
                Text("• DLSS: optional")
                Text("• DXMT / DXVK: Off")
            }
            .font(.callout)
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private var bottlePicker: some View {
        if model.bottles.count > 1 {
            HStack {
                Text("Star Rail bottle").fontWeight(.medium)
                Spacer()
                Picker("Star Rail bottle", selection: Binding(
                    get: { model.selectedBottleID ?? model.bottles.first?.id ?? "" },
                    set: { model.chooseBottle($0) }
                )) {
                    ForEach(model.bottles) { bottle in Text(bottle.name).tag(bottle.id) }
                }
                .frame(width: 260)
            }
        }
    }

    private var readyCheck: some View {
        VStack(spacing: 0) {
            RequirementRow(
                icon: "macbook",
                title: "CrossOver Preview",
                detail: model.snapshot?.crossoverFound == true ? "Detected" : "Install CrossOver Preview first",
                ok: model.snapshot?.crossoverFound == true,
                warning: model.snapshot?.crossoverFound != true
            ) { EmptyView() }
            Divider().padding(.leading, 44)
            RequirementRow(
                icon: "shippingbox",
                title: "Dedicated HoYoPlay + Star Rail bottle",
                detail: model.selectedBottle.map { "Detected: \($0.name)" } ?? "No Star Rail bottle found",
                ok: model.selectedBottle != nil,
                warning: model.selectedBottle == nil
            ) { EmptyView() }
            Divider().padding(.leading, 44)
            RequirementRow(
                icon: "gamecontroller",
                title: "Honkai: Star Rail",
                detail: model.snapshot?.gameFound == true ? "StarRail.exe found" : "Install Star Rail through HoYoPlay in this bottle",
                ok: model.snapshot?.gameFound == true,
                warning: model.snapshot?.gameFound != true
            ) { EmptyView() }
            Divider().padding(.leading, 44)
            RequirementRow(
                icon: "cpu",
                title: "Graphics: D3DMetal",
                detail: model.snapshot?.d3dMetalReady == true ? "Configured" : "Set Up Game will configure the tested Graphics: D3DMetal",
                ok: model.snapshot?.d3dMetalReady == true,
                warning: false
            ) { EmptyView() }
            Divider().padding(.leading, 44)
            RequirementRow(
                icon: "doc.badge.gearshape",
                title: "Jadeite \(HSRConstants.jadeiteVersion)",
                detail: model.snapshot?.jadeiteReady == true ? "Installed and checked" : "Set Up Game installs it automatically",
                ok: model.snapshot?.jadeiteReady == true,
                warning: false
            ) { EmptyView() }
        }
        .padding(.horizontal, 16)
        .background(.quaternary.opacity(0.22), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func launchCard(_ snapshot: PatchSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Label("Start Star Rail", systemImage: "play.fill")
                    .font(.headline)
                Spacer()
                if model.launchPrepared {
                    Text("READY NOW")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.green)
                }
            }

            if model.launchPrepared {
                Text("Ready. Click StarRail in CrossOver now.")
                    .font(.title3.weight(.bold))
                Text("The short launch fix is active for about 15 seconds. CrossOver should be in front now.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                Text("Press Prepare Launch, wait for the ready message, then click StarRail in CrossOver right away.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                Button(model.launchPrepared ? "Ready to Launch" : "Prepare Launch") { model.prepareLaunch() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!model.canPrepareLaunch || model.launchPrepared)
                Button("Repair Launcher") { model.repairLauncher() }
                    .disabled(!model.canRepairLauncher)
                Spacer()
            }

            if !snapshot.mainPatched {
                Text("Run Set Up Game once before using Prepare Launch.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background((model.launchPrepared ? Color.green : Color.orange).opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func fpsCard(_ snapshot: PatchSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Optional 120 FPS", systemImage: "gauge.with.dots.needle.67percent")
                    .font(.headline)
                Spacer()
                if let fps = snapshot.fps.currentFPS {
                    Text("Current setting: \(fps) FPS").font(.callout).foregroundStyle(.secondary)
                }
            }
            Text("For the first 120 FPS setup, set Star Rail to 30 FPS in-game, save it, then fully close Star Rail and HoYoPlay. Come back here and press Refresh.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(snapshot.fps.message)
                .font(.callout.weight(.medium))
            HStack(spacing: 10) {
                Button("Patch 120 FPS") { model.patch120() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!model.canPatch120)
                Button("Reapply 120 FPS") { model.repatch120() }
                    .disabled(!model.canRepatch120)
                Spacer()
            }
            if snapshot.fpsWasPatched {
                Text("If an update or settings change turns 120 FPS off, press Reapply 120 FPS. Your other graphics settings stay the same.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(.purple.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var actionBar: some View {
        HStack(spacing: 12) {
            Button("Undo Kaiozen Changes", role: .destructive) { model.restore() }
                .disabled(!model.canRestore)
            if model.selectedBottle != nil {
                Button("Open Bottle Folder") { model.openBottle() }
            }
            Spacer()
            Button { model.patch() } label: {
                HStack(spacing: 8) {
                    Image(systemName: model.snapshot?.mainPatched == true ? "arrow.clockwise" : "wand.and.stars")
                    Text(model.snapshot?.mainPatched == true ? "Run Setup Again" : "Set Up Game")
                        .fontWeight(.semibold)
                }
                .frame(minWidth: 170)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!model.canPatch)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}
