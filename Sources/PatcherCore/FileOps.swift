import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

public enum FileOps {
    public static func atomicCopy(from source: URL, to destination: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        let temp = destination.deletingLastPathComponent().appendingPathComponent(destination.lastPathComponent + ".tmp-" + UUID().uuidString)
        if fm.fileExists(atPath: temp.path) { try fm.removeItem(at: temp) }
        try fm.copyItem(at: source, to: temp)
        if fm.fileExists(atPath: destination.path) { try fm.removeItem(at: destination) }
        try fm.moveItem(at: temp, to: destination)
    }

    public static func atomicWrite(_ text: String, to destination: URL) throws {
        guard let data = text.data(using: .utf8) else {
            throw PatcherFailure("Kaiozen could not save one of its settings files.")
        }
        try atomicWrite(data, to: destination)
    }

    public static func atomicWrite(_ data: Data, to destination: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        let temp = destination.deletingLastPathComponent().appendingPathComponent(destination.lastPathComponent + ".tmp-" + UUID().uuidString)
        try data.write(to: temp, options: .atomic)
        if fm.fileExists(atPath: destination.path) { try fm.removeItem(at: destination) }
        try fm.moveItem(at: temp, to: destination)
    }

    @discardableResult
    public static func run(
        _ launchPath: String,
        _ arguments: [String],
        environment: [String: String]? = nil,
        timeout: TimeInterval = 8
    ) throws -> (Int32, String, String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: launchPath)
        p.arguments = arguments
        if let environment {
            p.environment = ProcessInfo.processInfo.environment.merging(environment) { _, new in new }
        }

        let out = Pipe()
        let err = Pipe()
        p.standardOutput = out
        p.standardError = err

        let finished = DispatchSemaphore(value: 0)
        p.terminationHandler = { _ in finished.signal() }

        try p.run()

        if finished.wait(timeout: .now() + timeout) == .timedOut {
            let pid = p.processIdentifier
            p.terminate()

            if finished.wait(timeout: .now() + 0.5) == .timedOut {
                _ = kill(pid, SIGKILL)
                _ = finished.wait(timeout: .now() + 0.5)
            }

            throw PatcherFailure("A helper took too long to respond. Try again after closing Star Rail and HoYoPlay.")
        }

        let stdout = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        let stderr = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        return (p.terminationStatus, stdout, stderr)
    }

    @discardableResult
    public static func spawn(
        _ launchPath: String,
        _ arguments: [String],
        environment: [String: String]? = nil
    ) throws -> Process {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: launchPath)
        p.arguments = arguments
        if let environment {
            p.environment = ProcessInfo.processInfo.environment.merging(environment) { _, new in new }
        }
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try p.run()
        return p
    }

    public static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    public static func appleScriptString(_ value: String) -> String {
        "\"" + value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }
}
