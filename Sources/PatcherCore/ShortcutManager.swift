import Foundation

public struct ShortcutBackup: Sendable {
    public let hadOriginal: Bool
    public let backupURL: URL?
}

public enum ShortcutManager {
    public static func backupIfNeeded(_ bottle: HSRBottle, state: PatchState?) throws -> ShortcutBackup {
        if let state, state.mainPatched {
            return .init(hadOriginal: state.hadOriginalShortcut, backupURL: state.shortcutBackupPath.map(URL.init(fileURLWithPath:)))
        }
        let source = HSRPaths.shortcut(bottle)
        guard FileManager.default.fileExists(atPath: source.path) else {
            return .init(hadOriginal: false, backupURL: nil)
        }
        let backup = HSRPaths.supportRoot.appendingPathComponent("Backups/\(safeName(bottle.name))-StarRail-original.lnk")
        try FileOps.atomicCopy(from: source, to: backup)
        return .init(hadOriginal: true, backupURL: backup)
    }

    public static func install(_ bottle: HSRBottle, jadeite: URL) throws {
        let fm = FileManager.default
        let bridge = HSRPaths.bridge(bottle)
        try fm.createDirectory(at: bridge, withIntermediateDirectories: true)
        let vbs = bridge.appendingPathComponent("Kaiozen-Build-StarRail-Shortcut.vbs")
        let proof = bridge.appendingPathComponent("Kaiozen-Shortcut-Proof.txt")
        let lnkWindows = #"C:\users\crossover\AppData\Roaming\Microsoft\Windows\Start Menu\StarRail.lnk"#
        let target = HSRPaths.zPath(jadeite)
        let game = HSRPaths.zPath(bottle.gameExe)
        let workdir = HSRPaths.zPath(bottle.gameExe.deletingLastPathComponent())
        let script = """
Option Explicit
Dim sh
Dim lnk
Dim fso
Dim out
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
Set lnk = sh.CreateShortcut("\(vbsEscape(lnkWindows))")
lnk.TargetPath = "\(vbsEscape(target))"
lnk.Arguments = Chr(34) & "\(vbsEscape(game))" & Chr(34) & " \(HSRConstants.launchArguments)"
lnk.WorkingDirectory = "\(vbsEscape(workdir))"
lnk.Description = "Honkai: Star Rail - Kaiozen Direct Jadeite"
lnk.Save
Set out = fso.CreateTextFile("C:\\HSRBridge\\Kaiozen-Shortcut-Proof.txt", True)
out.WriteLine "SHORTCUT_REBUILT=PASS"
out.Close
"""
        try FileOps.atomicWrite(script, to: vbs)
        try? fm.removeItem(at: proof)

        let runner = try CrossOverRunner(bottle: bottle)
        let vbsC = try HSRPaths.windowsCPath(vbs, bottle: bottle)
        let helper = try runner.spawnWindows("wscript.exe", arguments: [vbsC])

        // CrossOver's wrapper can remain alive even after WScript has already created
        // the shortcut. Verify the filesystem result instead of blocking on that wrapper.
        var ready = false
        for _ in 0..<120 {
            if fm.fileExists(atPath: proof.path), verify(bottle, jadeite: jadeite) {
                ready = true
                break
            }
            Thread.sleep(forTimeInterval: 0.025)
        }

        if helper.isRunning { helper.terminate() }
        try? fm.removeItem(at: proof)

        guard ready else {
            throw PatcherFailure("CrossOver did not create the Star Rail shortcut. Close HoYoPlay and other Windows apps in this bottle, then try again.")
        }
    }

    public static func verify(_ bottle: HSRBottle, jadeite: URL) -> Bool {
        let lnk = HSRPaths.shortcut(bottle)
        guard let data = try? Data(contentsOf: lnk) else { return false }
        let strings = searchableStrings(data)
        let lower = strings.lowercased()
        return lower.contains("jadeite.exe") &&
            lower.contains("starrail.exe") &&
            lower.contains("force-d3d11") &&
            lower.contains("disable-gpu-skinning") &&
            lower.contains(HSRPaths.zPath(jadeite).lowercased())
    }

    public static func verifyAny(_ bottle: HSRBottle) -> Bool {
        let lnk = HSRPaths.shortcut(bottle)
        guard let data = try? Data(contentsOf: lnk) else { return false }
        let lower = searchableStrings(data).lowercased()

        // Accept any direct macOS Z: path to Jadeite as long as the launcher also
        // contains the exact StarRail target and the two proven launch arguments.
        // This lets Kaiozen preserve a user's already-working shortcut even when
        // Jadeite lives outside Kaiozen's own Application Support folder.
        return lower.contains("jadeite.exe") &&
            lower.contains("starrail.exe") &&
            lower.contains("force-d3d11") &&
            lower.contains("disable-gpu-skinning") &&
            lower.contains("z:")
    }

    public static func restore(_ bottle: HSRBottle, state: PatchState) throws {
        guard state.mainPatched else { return }
        let lnk = HSRPaths.shortcut(bottle)
        if state.hadOriginalShortcut, let path = state.shortcutBackupPath {
            let backup = URL(fileURLWithPath: path)
            guard FileManager.default.fileExists(atPath: backup.path) else {
                throw PatcherFailure("The backup of your original Star Rail shortcut is missing.")
            }
            try FileOps.atomicCopy(from: backup, to: lnk)
        } else if FileManager.default.fileExists(atPath: lnk.path) {
            try FileManager.default.removeItem(at: lnk)
        }
    }

    private static func searchableStrings(_ data: Data) -> String {
        var result = String(decoding: data, as: UTF8.self)
        if data.count > 1 {
            var units: [UInt16] = []
            units.reserveCapacity(data.count / 2)
            var index = 0
            while index + 1 < data.count {
                let lo = UInt16(data[index])
                let hi = UInt16(data[index + 1]) << 8
                units.append(lo | hi)
                index += 2
            }
            result += "\n" + String(decoding: units, as: UTF16.self)
        }
        return result
    }

    private static func safeName(_ value: String) -> String {
        value.map { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" ? $0 : "_" }.reduce("") { $0 + String($1) }
    }

    private static func vbsEscape(_ value: String) -> String {
        value.replacingOccurrences(of: "\"", with: "\"\"")
    }
}
