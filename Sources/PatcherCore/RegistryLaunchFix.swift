import Foundation

public enum RegistryLaunchFix {
    public static func apply(_ bottle: HSRBottle) throws {
        guard !ProcessCheck.bottleHasWindowsProcesses(bottle) else {
            throw PatcherFailure("Close HoYoPlay and any Windows apps in this bottle before running setup.")
        }
        try RegistryGraphics.removeLaunchFixValues(bottle)
    }
}
