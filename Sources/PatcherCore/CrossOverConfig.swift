import Foundation

public struct CrossOverConfigStatus: Sendable {
    public let appFound: Bool
    public let d3dMetalReady: Bool
    public let values: [String: String]
}

public enum CrossOverConfig {
    public static func status(_ bottle: HSRBottle) -> CrossOverConfigStatus {
        let appFound = HSRPaths.findCrossOverPreview() != nil
        guard let text = try? String(contentsOf: HSRPaths.bottleConfig(bottle), encoding: .utf8) else {
            return .init(appFound: appFound, d3dMetalReady: false, values: [:])
        }
        let values = environmentValues(from: text)
        let ok = HSRConstants.requiredEnvironment.allSatisfy { values[$0.key] == $0.value }
        return .init(appFound: appFound, d3dMetalReady: ok, values: values)
    }

    public static func configureD3DMetal(_ bottle: HSRBottle) throws {
        let conf = HSRPaths.bottleConfig(bottle)
        guard FileManager.default.fileExists(atPath: conf.path) else {
            throw PatcherFailure("Kaiozen could not find this bottle's CrossOver settings.")
        }
        var lines = try String(contentsOf: conf, encoding: .utf8).components(separatedBy: .newlines)
        let keys = Set(HSRConstants.requiredEnvironment.keys)
        lines.removeAll { raw in
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard let equals = line.firstIndex(of: "=") else { return false }
            let key = unquote(line[..<equals].trimmingCharacters(in: .whitespaces))
            return keys.contains(key)
        }
        let inserts = HSRConstants.requiredEnvironment.keys.sorted().map { "\"\($0)\" = \"\(HSRConstants.requiredEnvironment[$0]!)\"" }
        if let section = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "[EnvironmentVariables]" }) {
            var insertion = lines.count
            if section + 1 < lines.count {
                for i in (section + 1)..<lines.count where lines[i].trimmingCharacters(in: .whitespaces).hasPrefix("[") {
                    insertion = i
                    break
                }
            }
            lines.insert(contentsOf: inserts, at: insertion)
        } else {
            lines += ["", "[EnvironmentVariables]"] + inserts
        }
        try FileOps.atomicWrite(lines.joined(separator: "\n"), to: conf)
        guard status(bottle).d3dMetalReady else {
            throw PatcherFailure("CrossOver did not save the D3DMetal setting.")
        }
    }

    public static func environmentValues(from text: String) -> [String: String] {
        var values: [String: String] = [:]
        var inEnvironment = false
        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("[") && line.hasSuffix("]") {
                inEnvironment = line == "[EnvironmentVariables]"
                continue
            }
            guard inEnvironment, let equals = line.firstIndex(of: "=") else { continue }
            let key = unquote(line[..<equals].trimmingCharacters(in: .whitespaces))
            let value = unquote(line[line.index(after: equals)...].trimmingCharacters(in: .whitespaces))
            if !key.isEmpty { values[key] = value }
        }
        return values
    }

    private static func unquote<S: StringProtocol>(_ raw: S) -> String {
        let text = String(raw)
        guard text.count >= 2, text.first == "\"", text.last == "\"" else { return text }
        return String(text.dropFirst().dropLast())
    }
}
