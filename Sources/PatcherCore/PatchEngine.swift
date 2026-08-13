import Foundation

public final class PatchEngine: @unchecked Sendable {
    public let bottle: HSRBottle
    public let store = StateStore()

    public init(bottle: HSRBottle) {
        self.bottle = bottle
    }

    public func snapshot() -> PatchSnapshot {
        let state = store.load()
        let crossover = HSRPaths.findCrossOverPreview() != nil
        let gameFound = FileManager.default.fileExists(atPath: bottle.gameExe.path)
        let hoyo = FileManager.default.fileExists(atPath: bottle.hoYoPlayRoot.path)
        let jadeiteReady = JadeiteManager.isCompleteManagedInstall()
        let config = CrossOverConfig.status(bottle)
        let launcher = jadeiteReady && ShortcutManager.verify(bottle, jadeite: JadeiteManager.managedExecutable)
        let launchFix = LaunchGateInstaller.status(bottle)
        let fps = RegistryGraphics.status(bottle)
        let gameHash = try? Hashing.sha256(bottle.gameExe)
        let updated = state?.mainPatched == true && state?.gameSHA256 != nil && state?.gameSHA256 != gameHash
        let patched = state?.mainPatched == true && jadeiteReady && launcher && launchFix && config.d3dMetalReady

        let message: String
        if patched {
            message = updated
                ? "Star Rail was updated. Run Setup Again before playing."
                : "Ready to play. Press Prepare Launch, then click StarRail in CrossOver right away."
        } else if !gameFound {
            message = "I could not find Star Rail in this bottle."
        } else if !jadeiteReady {
            message = "Set Up Game will install the Jadeite files automatically."
        } else if !launcher {
            message = "Set Up Game will create the Star Rail shortcut."
        } else {
            message = "Set Up Game will finish the D3DMetal launch setup."
        }

        return .init(
            crossoverFound: crossover,
            bottleFound: true,
            hoYoPlayFound: hoyo,
            gameFound: gameFound,
            jadeiteReady: jadeiteReady,
            d3dMetalReady: config.d3dMetalReady,
            launcherReady: launcher,
            networkGateReady: launchFix,
            mainPatched: patched,
            gameUpdated: updated,
            fps: fps,
            fpsWasPatched: state?.fpsWasPatched == true,
            message: message
        )
    }

    public func patch() throws {
        guard !ProcessCheck.starRailRunning() else { throw PatcherFailure("Close Star Rail before running setup.") }
        guard !ProcessCheck.bottleHasWindowsProcesses(bottle) else {
            throw PatcherFailure("Close HoYoPlay and any Windows apps in this bottle first. CrossOver itself can stay open.")
        }
        guard FileManager.default.fileExists(atPath: bottle.gameExe.path) else {
            throw PatcherFailure("Star Rail is not installed in the selected bottle.")
        }

        let old = store.load()
        let backup = try ShortcutManager.backupIfNeeded(bottle, state: old)
        let gameHash = try Hashing.sha256(bottle.gameExe)

        // Separate transaction backup: if this setup fails for any reason,
        // restore the exact launcher that was working immediately before this run,
        // even when an older patcher state file already owns a different restore backup.
        let currentShortcut = HSRPaths.shortcut(bottle)
        let transactionBackup = HSRPaths.supportRoot.appendingPathComponent("Backups/\(safeBottleName())-StarRail-v019-prechange.lnk")
        let hadTransactionShortcut = FileManager.default.fileExists(atPath: currentShortcut.path)
        if hadTransactionShortcut {
            try FileOps.atomicCopy(from: currentShortcut, to: transactionBackup)
        }

        // Download and verify all five runtime files before touching the launcher.
        let managedJadeite = try JadeiteManager.ensureInstalled()
        let jadeiteHash = try Hashing.sha256(managedJadeite)

        let launcherAlreadyManaged = ShortcutManager.verify(bottle, jadeite: managedJadeite)
        let launcherHashBefore = launcherAlreadyManaged ? (try? Hashing.sha256(HSRPaths.shortcut(bottle))) : nil
        var replacedShortcut = false
        var launchFixInstalled = false

        do {
            try CrossOverConfig.configureD3DMetal(bottle)
            try RegistryLaunchFix.apply(bottle)

            if !launcherAlreadyManaged {
                try ShortcutManager.install(bottle, jadeite: managedJadeite)
                replacedShortcut = true
            }

            try LaunchGateInstaller.install(bottle)
            launchFixInstalled = true

            if launcherAlreadyManaged, let launcherHashBefore {
                let launcherHashAfter = try Hashing.sha256(HSRPaths.shortcut(bottle))
                guard launcherHashAfter == launcherHashBefore else {
                    throw PatcherFailure("Your Star Rail shortcut changed while setup was running, so Kaiozen stopped instead of overwriting it.")
                }
            }

            guard ShortcutManager.verify(bottle, jadeite: managedJadeite) else {
                throw PatcherFailure("The Star Rail shortcut could not be verified.")
            }

            var state = old ?? PatchState(
                version: HSRConstants.version,
                bottleName: bottle.name,
                gamePath: bottle.gameExe.path,
                gameSHA256: gameHash,
                jadeiteSHA256: jadeiteHash,
                mainPatched: true,
                hadOriginalShortcut: backup.hadOriginal,
                shortcutBackupPath: backup.backupURL?.path,
                fpsWasPatched: false,
                fpsOriginal: nil,
                installedAt: Date()
            )
            state.version = HSRConstants.version
            state.bottleName = bottle.name
            state.gamePath = bottle.gameExe.path
            state.gameSHA256 = gameHash
            state.jadeiteSHA256 = jadeiteHash
            state.mainPatched = true
            state.hadOriginalShortcut = backup.hadOriginal
            state.shortcutBackupPath = backup.backupURL?.path
            try store.save(state)

            let final = snapshot()
            guard final.mainPatched else {
                throw PatcherFailure("Setup finished, but the final check failed.")
            }
            try? FileManager.default.removeItem(at: transactionBackup)
        } catch {
            if launchFixInstalled { try? LaunchGateInstaller.remove() }
            if replacedShortcut {
                if hadTransactionShortcut, FileManager.default.fileExists(atPath: transactionBackup.path) {
                    try? FileOps.atomicCopy(from: transactionBackup, to: currentShortcut)
                } else if FileManager.default.fileExists(atPath: currentShortcut.path) {
                    try? FileManager.default.removeItem(at: currentShortcut)
                }
            }
            try? FileManager.default.removeItem(at: transactionBackup)
            throw error
        }
    }

    public func repairLauncher() throws {
        guard !ProcessCheck.starRailRunning() else { throw PatcherFailure("Close Star Rail before repairing the shortcut.") }
        guard !ProcessCheck.bottleHasWindowsProcesses(bottle) else {
            throw PatcherFailure("Close HoYoPlay and any Windows apps in this bottle before repairing the shortcut.")
        }
        let managedJadeite = try JadeiteManager.ensureInstalled()
        try ShortcutManager.install(bottle, jadeite: managedJadeite)
        guard ShortcutManager.verify(bottle, jadeite: managedJadeite) else {
            throw PatcherFailure("The shortcut was rebuilt, but Kaiozen could not verify it.")
        }
    }

    public func prepareLaunch() throws {
        guard snapshot().mainPatched else {
            throw PatcherFailure("Run Set Up Game once before using Prepare Launch.")
        }
        try LaunchGateInstaller.prepareLaunch()
    }

    public func patch120FPS(require30: Bool) throws {
        let current = RegistryGraphics.status(bottle)
        if require30 && current.currentFPS != 30 {
            throw PatcherFailure("Set Star Rail to 30 FPS in-game, save it, fully close the game, then press Refresh before enabling 120 FPS.")
        }

        let old = store.load()
        let original = old?.fpsOriginal ?? current.currentFPS
        try RegistryGraphics.setFPS(120, bottle: bottle)

        let gameHash = (try? Hashing.sha256(bottle.gameExe)) ?? ""
        var state = old ?? PatchState(
            version: HSRConstants.version,
            bottleName: bottle.name,
            gamePath: bottle.gameExe.path,
            gameSHA256: gameHash,
            jadeiteSHA256: "",
            mainPatched: false,
            hadOriginalShortcut: false,
            shortcutBackupPath: nil,
            fpsWasPatched: true,
            fpsOriginal: original ?? 30,
            installedAt: Date()
        )
        state.version = HSRConstants.version
        state.bottleName = bottle.name
        state.gamePath = bottle.gameExe.path
        state.fpsWasPatched = true
        state.fpsOriginal = old?.fpsOriginal ?? original ?? 30
        try store.save(state)
    }

    public func restore() throws {
        guard !ProcessCheck.starRailRunning() else { throw PatcherFailure("Close Star Rail before undoing Kaiozen changes.") }
        guard !ProcessCheck.bottleHasWindowsProcesses(bottle) else {
            throw PatcherFailure("Close HoYoPlay and any Windows apps in this bottle before undoing changes.")
        }
        guard let state = store.load() else { return }
        if state.fpsWasPatched, let original = state.fpsOriginal {
            try? RegistryGraphics.setFPS(original, bottle: bottle)
        }
        if state.mainPatched {
            try ShortcutManager.restore(bottle, state: state)
            try LaunchGateInstaller.remove()
            JadeiteManager.removeManagedInstall()
        }
        store.remove()
    }
    private func safeBottleName() -> String {
        bottle.name.map { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" ? $0 : "_" }
            .reduce("") { $0 + String($1) }
    }

}
