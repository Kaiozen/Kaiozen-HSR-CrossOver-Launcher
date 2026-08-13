import Foundation

public enum HSRConstants {
    public static let appName = "Kaiozen HSR CrossOver Launcher"
    public static let version = "0.1.9"
    public static let gameExe = "StarRail.exe"
    public static let gameRelativePath = "drive_c/Program Files/HoYoPlay/games/Star Rail Games/StarRail.exe"
    public static let hoYoPlayRelativeRoot = "drive_c/Program Files/HoYoPlay"
    public static let registryKey = #"HKCU\Software\Cognosphere\Star Rail"#
    public static let graphicsPrefix = "GraphicsSettings_Model_"
    public static let webViewValue = "MIHOYOSDK_WEBVIEW_RENDER_METHOD_h1573598267"
    public static let abTestPrefix = "HOYO_WEBVIEW_RENDER_METHOD_ABTEST_"
    public static let launchHost = "globaldp-prod-os01.starrails.com"
    public static let launchArguments = "-- -disable-gpu-skinning -force-d3d11"
    public static let bridgeFolder = "HSRBridge"
    public static let shortcutName = "StarRail.lnk"
    // Kept for compatibility with v0.1.8 installs and the runtime-tested Jadeite path.
    public static let appSupportFolder = "Kaiozen HSR CrossOver Patcher"

    // Pinned package proven on the development Mac. Kaiozen downloads the complete
    // Jadeite package and verifies every runtime file before creating the launcher.
    public static let jadeiteVersion = "4.1.0"
    public static let jadeiteArchiveURL = "https://codeberg.org/mkrsym1/jadeite/releases/download/v4.1.0/v4.1.0.zip"
    public static let jadeiteFiles: [String: String] = [
        "jadeite.exe": "b784e84924ff6e62050bf0d41272cd54a9e71881f77d4bfc8fe1fc52ed81eed9",
        "game_payload.dll": "08dc4aff0008aa3752e58a7d922986906f7e39c34cc6b52b44394ac5cf9e1fd9",
        "launcher_payload.dll": "165d7efbf854367ff06c4a2404687680765e0f5ca3acb13de84e7c4b018f65ff",
        "LICENSE.txt": "8857555c6f26947270b1a7312c69a277eef127b28ae6ecfb593348c2533e4a1d",
        "block_analytics.sh": "694c17c4310130dd5058056cca7851341056e7ab3404959ab9880ed9b875287e"
    ]

    public static let rootHelperPath = "/usr/local/libexec/kaiozen-hsr-netfix-triggered"
    public static let sudoersPath = "/etc/sudoers.d/kaiozen-hsr-netfix-triggered"
    public static let networkMarker = "/tmp/kaiozen-hsr-netfix.active"
    public static let hostsTag = "# KAIOZEN_HSR_LAUNCH_FIX"
    public static let requiredEnvironment: [String: String] = [
        "WINED3DMETAL": "1",
        "WINEDXVK": "0",
        "CX_GRAPHICS_BACKEND": "d3dmetal"
    ]
}

public struct PatcherFailure: LocalizedError, Sendable {
    public let message: String
    public init(_ message: String) { self.message = message }
    public var errorDescription: String? { message }
}
