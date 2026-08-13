import Foundation

public enum Privilege {
    public static func runScriptAsAdministrator(_ script: URL) throws {
        let command = "/bin/zsh " + FileOps.shellQuote(script.path)
        let appleScript = "do shell script \(FileOps.appleScriptString(command)) with administrator privileges"
        let result = try FileOps.run("/usr/bin/osascript", ["-e", appleScript], timeout: 180)
        guard result.0 == 0 else {
            throw PatcherFailure("Administrator access was not granted. \(result.2.trimmingCharacters(in: .whitespacesAndNewlines))")
        }
    }
}
