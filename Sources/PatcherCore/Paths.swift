import Foundation

public enum HSRPaths {
    public static var home: URL { FileManager.default.homeDirectoryForCurrentUser }

    public static var bottlesRoot: URL {
        home.appendingPathComponent("Library/Application Support/CrossOver/Bottles", isDirectory: true)
    }

    public static var supportRoot: URL {
        home.appendingPathComponent("Library/Application Support/\(HSRConstants.appSupportFolder)", isDirectory: true)
    }

    public static var managedJadeiteDirectory: URL {
        supportRoot.appendingPathComponent("Jadeite/\(HSRConstants.jadeiteVersion)", isDirectory: true)
    }

    public static var savedJadeite: URL {
        managedJadeiteDirectory.appendingPathComponent("jadeite.exe")
    }

    public static var stateFile: URL {
        supportRoot.appendingPathComponent("state.json")
    }

    public static func findCrossOverPreview() -> URL? {
        let candidates = [
            home.appendingPathComponent("Applications/CrossOver Preview.app"),
            URL(fileURLWithPath: "/Applications/CrossOver Preview.app")
        ]
        return candidates.first { FileManager.default.fileExists(atPath: $0.path) }
    }

    public static func wineExecutable() -> URL? {
        findCrossOverPreview()?.appendingPathComponent("Contents/SharedSupport/CrossOver/bin/wine")
    }

    public static func cxassocExecutable() -> URL? {
        findCrossOverPreview()?.appendingPathComponent("Contents/SharedSupport/CrossOver/bin/cxassoc")
    }

    public static func detectBottles() -> [HSRBottle] {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(at: bottlesRoot, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else { return [] }
        return entries.compactMap { root in
            let game = root.appendingPathComponent(HSRConstants.gameRelativePath)
            let hoyo = root.appendingPathComponent(HSRConstants.hoYoPlayRelativeRoot)
            guard fm.fileExists(atPath: game.path), fm.fileExists(atPath: hoyo.path) else { return nil }
            return HSRBottle(name: root.lastPathComponent, root: root, gameExe: game, hoYoPlayRoot: hoyo)
        }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    public static func bridge(_ bottle: HSRBottle) -> URL {
        bottle.root.appendingPathComponent("drive_c/\(HSRConstants.bridgeFolder)", isDirectory: true)
    }

    public static func shortcut(_ bottle: HSRBottle) -> URL {
        bottle.root.appendingPathComponent("drive_c/users/crossover/AppData/Roaming/Microsoft/Windows/Start Menu/\(HSRConstants.shortcutName)")
    }

    public static func bottleConfig(_ bottle: HSRBottle) -> URL {
        bottle.root.appendingPathComponent("cxbottle.conf")
    }

    public static func zPath(_ url: URL) -> String {
        let normalized = url.standardizedFileURL.path
        return "Z:" + normalized.replacingOccurrences(of: "/", with: "\\")
    }

    public static func windowsCPath(_ url: URL, bottle: HSRBottle) throws -> String {
        let drive = bottle.root.appendingPathComponent("drive_c").standardizedFileURL.path
        let target = url.standardizedFileURL.path
        guard target == drive || target.hasPrefix(drive + "/") else {
            throw PatcherFailure("The requested file is outside the selected CrossOver bottle.")
        }
        var relative = String(target.dropFirst(drive.count))
        if relative.hasPrefix("/") { relative.removeFirst() }
        return "C:\\" + relative.replacingOccurrences(of: "/", with: "\\")
    }
}
