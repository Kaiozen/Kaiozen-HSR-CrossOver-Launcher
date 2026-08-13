import Foundation

public enum ProcessCheck {
    public static func starRailRunning() -> Bool {
        guard let result = try? FileOps.run("/bin/ps", ["-axo", "command="]) else { return false }
        let text = result.1.lowercased()
        return text.contains("starrail.exe") || text.contains("jadeite.exe")
    }

    public static func bottleHasWindowsProcesses(_ bottle: HSRBottle) -> Bool {
        guard let result = try? FileOps.run("/bin/ps", ["-axo", "command="]) else { return false }
        let bottleNeedle = bottle.name.lowercased()
        for raw in result.1.components(separatedBy: .newlines) {
            let line = raw.lowercased()
            guard line.contains(bottleNeedle) else { continue }
            if line.contains("/wine") ||
               line.contains("wineserver") ||
               line.contains("hoyoplay") ||
               line.contains("starrail") ||
               line.contains("jadeite") {
                return true
            }
        }
        return false
    }
}
