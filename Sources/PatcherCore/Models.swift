import Foundation

public struct HSRBottle: Identifiable, Hashable, Sendable {
    public let name: String
    public let root: URL
    public let gameExe: URL
    public let hoYoPlayRoot: URL

    public var id: String { root.path }
}

public struct FPSStatus: Sendable, Equatable {
    public let valueName: String?
    public let currentFPS: Int?
    public let patchableFrom30: Bool
    public let message: String

    public init(valueName: String?, currentFPS: Int?, patchableFrom30: Bool, message: String) {
        self.valueName = valueName
        self.currentFPS = currentFPS
        self.patchableFrom30 = patchableFrom30
        self.message = message
    }
}

public struct PatchSnapshot: Sendable {
    public let crossoverFound: Bool
    public let bottleFound: Bool
    public let hoYoPlayFound: Bool
    public let gameFound: Bool
    public let jadeiteReady: Bool
    public let d3dMetalReady: Bool
    public let launcherReady: Bool
    public let networkGateReady: Bool
    public let mainPatched: Bool
    public let gameUpdated: Bool
    public let fps: FPSStatus
    public let fpsWasPatched: Bool
    public let message: String

    public init(crossoverFound: Bool, bottleFound: Bool, hoYoPlayFound: Bool, gameFound: Bool, jadeiteReady: Bool, d3dMetalReady: Bool, launcherReady: Bool, networkGateReady: Bool, mainPatched: Bool, gameUpdated: Bool, fps: FPSStatus, fpsWasPatched: Bool, message: String) {
        self.crossoverFound = crossoverFound
        self.bottleFound = bottleFound
        self.hoYoPlayFound = hoYoPlayFound
        self.gameFound = gameFound
        self.jadeiteReady = jadeiteReady
        self.d3dMetalReady = d3dMetalReady
        self.launcherReady = launcherReady
        self.networkGateReady = networkGateReady
        self.mainPatched = mainPatched
        self.gameUpdated = gameUpdated
        self.fps = fps
        self.fpsWasPatched = fpsWasPatched
        self.message = message
    }
}

public struct PatchState: Codable, Sendable {
    public var version: String
    public var bottleName: String
    public var gamePath: String
    public var gameSHA256: String
    public var jadeiteSHA256: String
    public var mainPatched: Bool
    public var hadOriginalShortcut: Bool
    public var shortcutBackupPath: String?
    public var fpsWasPatched: Bool
    public var fpsOriginal: Int?
    public var installedAt: Date

    public init(
        version: String,
        bottleName: String,
        gamePath: String,
        gameSHA256: String,
        jadeiteSHA256: String,
        mainPatched: Bool,
        hadOriginalShortcut: Bool,
        shortcutBackupPath: String?,
        fpsWasPatched: Bool,
        fpsOriginal: Int?,
        installedAt: Date
    ) {
        self.version = version
        self.bottleName = bottleName
        self.gamePath = gamePath
        self.gameSHA256 = gameSHA256
        self.jadeiteSHA256 = jadeiteSHA256
        self.mainPatched = mainPatched
        self.hadOriginalShortcut = hadOriginalShortcut
        self.shortcutBackupPath = shortcutBackupPath
        self.fpsWasPatched = fpsWasPatched
        self.fpsOriginal = fpsOriginal
        self.installedAt = installedAt
    }
}
