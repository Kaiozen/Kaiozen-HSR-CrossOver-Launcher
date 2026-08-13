import Foundation

public enum Hashing {
    public static func sha256(_ url: URL) throws -> String {
        let result = try FileOps.run("/usr/bin/shasum", ["-a", "256", url.path])
        guard result.0 == 0, let hash = result.1.split(whereSeparator: { $0.isWhitespace }).first else {
            throw PatcherFailure("Kaiozen could not verify \(url.lastPathComponent).")
        }
        return String(hash).lowercased()
    }
}
