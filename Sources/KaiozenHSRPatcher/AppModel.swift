import Foundation
import SwiftUI
import AppKit
import PatcherCore

@MainActor
final class AppModel: ObservableObject {
    enum Page: String, CaseIterable, Identifiable {
        case home = "Home"
        case safety = "Safety"
        case about = "About"
        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .home: return "house"
            case .safety: return "exclamationmark.shield"
            case .about: return "info.circle"
            }
        }
    }

    @Published var selectedPage: Page? = .home
    @Published var bottles: [HSRBottle] = []
    @Published var selectedBottleID: String?
    @Published var snapshot: PatchSnapshot?
    @Published var isBusy = false
    @Published var isRefreshing = false
    @Published var progressText = ""
    @Published var errorMessage: String?
    @Published var successMessage: String?
    @Published var launchPrepared = false

    init() {
        Task { await refreshAsync() }
    }

    var selectedBottle: HSRBottle? {
        if let selectedBottleID, let found = bottles.first(where: { $0.id == selectedBottleID }) { return found }
        return bottles.first
    }

    var engine: PatchEngine? { selectedBottle.map(PatchEngine.init(bottle:)) }

    var canPatch: Bool {
        guard !isBusy, !isRefreshing, let selectedBottle else { return false }
        return HSRPaths.findCrossOverPreview() != nil &&
            FileManager.default.fileExists(atPath: selectedBottle.gameExe.path)
    }

    var canPrepareLaunch: Bool {
        snapshot?.mainPatched == true && !isBusy && !isRefreshing
    }

    var canRepairLauncher: Bool {
        snapshot?.mainPatched == true && !isBusy && !isRefreshing
    }

    var canRestore: Bool { engine?.store.load() != nil && !isBusy && !isRefreshing }

    var canPatch120: Bool {
        snapshot?.fps.patchableFrom30 == true && !isBusy && !isRefreshing
    }

    var canRepatch120: Bool {
        snapshot?.fpsWasPatched == true && !isBusy && !isRefreshing
    }

    func refresh() {
        guard !isRefreshing else { return }
        Task { await refreshAsync() }
    }

    private func refreshAsync() async {
        guard !isRefreshing else { return }
        isRefreshing = true

        let previousID = selectedBottleID
        let result = await Task.detached(priority: .userInitiated) { () -> ([HSRBottle], String?, PatchSnapshot) in
            let bottles = HSRPaths.detectBottles()
            let selected: HSRBottle?

            if let previousID, let previous = bottles.first(where: { $0.id == previousID }) {
                selected = previous
            } else {
                selected = bottles.first
            }

            let snapshot: PatchSnapshot
            if let selected {
                snapshot = PatchEngine(bottle: selected).snapshot()
            } else {
                snapshot = PatchSnapshot(
                    crossoverFound: HSRPaths.findCrossOverPreview() != nil,
                    bottleFound: false,
                    hoYoPlayFound: false,
                    gameFound: false,
                    jadeiteReady: JadeiteManager.isCompleteManagedInstall(),
                    d3dMetalReady: false,
                    launcherReady: false,
                    networkGateReady: false,
                    mainPatched: false,
                    gameUpdated: false,
                    fps: .init(
                        valueName: nil,
                        currentFPS: nil,
                        patchableFrom30: false,
                        message: "Install HoYoPlay and HSR in a dedicated CrossOver bottle first."
                    ),
                    fpsWasPatched: false,
                    message: "No dedicated HSR CrossOver bottle was detected."
                )
            }

            return (bottles, selected?.id, snapshot)
        }.value

        bottles = result.0
        selectedBottleID = result.1
        snapshot = result.2
        isRefreshing = false
    }

    func chooseBottle(_ id: String) {
        selectedBottleID = id
        refreshSnapshotOnly()
    }

    func patch() {
        guard let engine else {
            errorMessage = "Choose your Star Rail bottle first."
            return
        }
        isBusy = true
        launchPrepared = false
        progressText = snapshot?.mainPatched == true
            ? "Checking Jadeite and your Star Rail shortcut…"
            : "Setting up Jadeite and the Star Rail launcher…"

        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try engine.patch()
                }.value
                successMessage = "Setup finished. When you want to play, press Prepare Launch and then click StarRail in CrossOver."
            } catch {
                errorMessage = error.localizedDescription
            }
            progressText = ""
            isBusy = false
            await refreshAsync()
        }
    }

    func prepareLaunch() {
        guard let engine else { return }
        isBusy = true
        launchPrepared = false
        progressText = "Getting Star Rail ready to launch…"

        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try engine.prepareLaunch()
                }.value
                launchPrepared = true
                progressText = ""
                isBusy = false

                if let crossover = HSRPaths.findCrossOverPreview() {
                    NSWorkspace.shared.open(crossover)
                }

                Task {
                    try? await Task.sleep(for: .seconds(15.5))
                    launchPrepared = false
                }
            } catch {
                progressText = ""
                isBusy = false
                errorMessage = error.localizedDescription
                await refreshAsync()
            }
        }
    }

    func repairLauncher() {
        guard let engine else { return }
        isBusy = true
        launchPrepared = false
        progressText = "Repairing the Star Rail shortcut…"
        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try engine.repairLauncher()
                }.value
                successMessage = "The Star Rail shortcut was repaired and checked."
            } catch {
                errorMessage = error.localizedDescription
            }
            progressText = ""
            isBusy = false
            await refreshAsync()
        }
    }

    func patch120() { apply120(require30: true) }
    func repatch120() { apply120(require30: false) }

    private func apply120(require30: Bool) {
        guard let engine else { return }
        isBusy = true
        progressText = require30 ? "Setting Star Rail to 120 FPS…" : "Applying 120 FPS again…"
        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try engine.patch120FPS(require30: require30)
                }.value
                successMessage = require30
                    ? "120 FPS is set. You can launch the game now."
                    : "120 FPS was applied again."
            } catch {
                errorMessage = error.localizedDescription
            }
            progressText = ""
            isBusy = false
            await refreshAsync()
        }
    }

    func restore() {
        guard let engine else { return }
        isBusy = true
        launchPrepared = false
        progressText = "Undoing Kaiozen's changes…"
        Task {
            do {
                try await Task.detached(priority: .userInitiated) { try engine.restore() }.value
                successMessage = "Kaiozen's changes were removed. HoYoPlay and Star Rail are still installed."
            } catch {
                errorMessage = error.localizedDescription
            }
            progressText = ""
            isBusy = false
            await refreshAsync()
        }
    }

    func openBottle() {
        guard let root = selectedBottle?.root else { return }
        NSWorkspace.shared.open(root)
    }

    private func refreshSnapshotOnly() {
        guard let bottle = selectedBottle else { return }
        isRefreshing = true
        Task {
            let newSnapshot = await Task.detached(priority: .userInitiated) {
                PatchEngine(bottle: bottle).snapshot()
            }.value
            snapshot = newSnapshot
            isRefreshing = false
        }
    }
}
