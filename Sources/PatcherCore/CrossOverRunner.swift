import Foundation

public struct CrossOverRunner: Sendable {
    public let bottle: HSRBottle
    public let wine: URL

    public init(bottle: HSRBottle) throws {
        self.bottle = bottle
        guard let wine = HSRPaths.wineExecutable(), FileManager.default.isExecutableFile(atPath: wine.path) else {
            throw PatcherFailure("Kaiozen could not find CrossOver Preview's game runner.")
        }
        self.wine = wine
    }

    private func resolvedExecutable(_ executable: String) -> String {
        switch executable.lowercased() {
        case "reg.exe": return "c:/windows/system32/reg.exe"
        case "wscript.exe": return "c:/windows/system32/wscript.exe"
        case "cscript.exe": return "c:/windows/system32/cscript.exe"
        default: return executable
        }
    }

    private func arguments(_ executable: String, _ arguments: [String]) -> [String] {
        [
            "--bottle", bottle.name,
            "--cx-app", resolvedExecutable(executable),
            "--"
        ] + arguments
    }

    @discardableResult
    public func runWindows(
        _ executable: String,
        arguments: [String] = [],
        timeout: TimeInterval = 12
    ) throws -> (Int32, String, String) {
        try FileOps.run(wine.path, self.arguments(executable, arguments), timeout: timeout)
    }

    /// Starts a tiny helper without waiting for CrossOver's wrapper to decide that every
    /// Wine child is finished. ShortcutManager polls the resulting .lnk on disk instead.
    @discardableResult
    public func spawnWindows(_ executable: String, arguments: [String] = []) throws -> Process {
        try FileOps.spawn(wine.path, self.arguments(executable, arguments))
    }
}
