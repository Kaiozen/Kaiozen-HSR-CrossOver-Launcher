import Foundation

public enum JadeiteManager {
    public static var managedExecutable: URL { HSRPaths.savedJadeite }

    public static func detected(bottle: HSRBottle? = nil) -> URL? {
        isCompleteManagedInstall() ? managedExecutable : nil
    }

    public static func isValid(_ url: URL) -> Bool {
        guard let data = try? Data(contentsOf: url, options: [.mappedIfSafe]), data.count > 2 else { return false }
        return data[0] == 0x4D && data[1] == 0x5A
    }

    public static func isCompleteManagedInstall() -> Bool {
        let root = HSRPaths.managedJadeiteDirectory
        for (name, expected) in HSRConstants.jadeiteFiles {
            let file = root.appendingPathComponent(name)
            guard FileManager.default.fileExists(atPath: file.path),
                  let actual = try? Hashing.sha256(file),
                  actual.lowercased() == expected.lowercased() else {
                return false
            }
        }
        return isValid(managedExecutable)
    }

    @discardableResult
    public static func ensureInstalled() throws -> URL {
        if isCompleteManagedInstall() { return managedExecutable }

        let fm = FileManager.default
        try fm.createDirectory(at: HSRPaths.supportRoot, withIntermediateDirectories: true)

        let staging = HSRPaths.supportRoot.appendingPathComponent("Jadeite/.staging-\(UUID().uuidString)", isDirectory: true)
        let archive = staging.appendingPathComponent("jadeite-v\(HSRConstants.jadeiteVersion).zip")
        let extracted = staging.appendingPathComponent("extracted", isDirectory: true)

        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: staging) }

        do {
            try fm.createDirectory(at: extracted, withIntermediateDirectories: true)

            let download = try FileOps.run(
                "/usr/bin/curl",
                ["-L", "--fail", "--silent", "--show-error", "--connect-timeout", "20", "--max-time", "180", "-o", archive.path, HSRConstants.jadeiteArchiveURL],
                timeout: 190
            )
            guard download.0 == 0, fm.fileExists(atPath: archive.path) else {
                throw PatcherFailure("Could not download Jadeite v\(HSRConstants.jadeiteVersion). \(download.2.trimmingCharacters(in: .whitespacesAndNewlines))")
            }

            let unzip = try FileOps.run("/usr/bin/ditto", ["-x", "-k", archive.path, extracted.path], timeout: 60)
            guard unzip.0 == 0 else {
                throw PatcherFailure("Jadeite downloaded, but it could not be unpacked. \(unzip.2.trimmingCharacters(in: .whitespacesAndNewlines))")
            }

            guard let payloadRoot = findPayloadRoot(in: extracted) else {
                throw PatcherFailure("The Jadeite download is missing files this launcher needs.")
            }

            try verifyPayload(at: payloadRoot)

            let target = HSRPaths.managedJadeiteDirectory
            let parent = target.deletingLastPathComponent()
            try fm.createDirectory(at: parent, withIntermediateDirectories: true)
            let replacement = parent.appendingPathComponent(".replacement-\(UUID().uuidString)", isDirectory: true)
            try fm.createDirectory(at: replacement, withIntermediateDirectories: true)

            for name in HSRConstants.jadeiteFiles.keys.sorted() {
                try FileOps.atomicCopy(from: payloadRoot.appendingPathComponent(name), to: replacement.appendingPathComponent(name))
            }
            try verifyPayload(at: replacement)

            if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
            try fm.moveItem(at: replacement, to: target)
            try verifyPayload(at: target)

            return managedExecutable
        } catch {
            throw error
        }
    }

    public static func removeManagedInstall() {
        try? FileManager.default.removeItem(at: HSRPaths.managedJadeiteDirectory)
    }

    private static func findPayloadRoot(in extracted: URL) -> URL? {
        let fm = FileManager.default
        if hasExpectedNames(extracted) { return extracted }
        guard let enumerator = fm.enumerator(at: extracted, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else { return nil }
        for case let url as URL in enumerator {
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue, hasExpectedNames(url) {
                return url
            }
        }
        return nil
    }

    private static func hasExpectedNames(_ root: URL) -> Bool {
        HSRConstants.jadeiteFiles.keys.allSatisfy {
            FileManager.default.fileExists(atPath: root.appendingPathComponent($0).path)
        }
    }

    private static func verifyPayload(at root: URL) throws {
        for (name, expected) in HSRConstants.jadeiteFiles {
            let file = root.appendingPathComponent(name)
            guard FileManager.default.fileExists(atPath: file.path) else {
                throw PatcherFailure("Jadeite is missing \(name).")
            }
            let actual = try Hashing.sha256(file)
            guard actual.lowercased() == expected.lowercased() else {
                throw PatcherFailure("The downloaded Jadeite file did not match the expected version: \(name). Kaiozen will not use it.")
            }
        }
        guard isValid(root.appendingPathComponent("jadeite.exe")) else {
            throw PatcherFailure("The Jadeite download does not contain a usable jadeite.exe.")
        }
    }
}
