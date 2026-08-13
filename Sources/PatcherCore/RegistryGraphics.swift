import Foundation

public struct GraphicsSettingsRecord: Sendable {
    public let valueName: String
    public let json: [String: JSONValue]
}

public enum JSONValue: Sendable, Equatable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case null
    case array([JSONValue])
    case object([String: JSONValue])

    init(any: Any) throws {
        switch any {
        case let value as String: self = .string(value)
        case let value as Bool: self = .bool(value)
        case let value as NSNumber: self = .number(value.doubleValue)
        case _ as NSNull: self = .null
        case let value as [Any]: self = .array(try value.map(JSONValue.init(any:)))
        case let value as [String: Any]: self = .object(try value.mapValues(JSONValue.init(any:)))
        default: throw PatcherFailure("Star Rail saved an unsupported graphics setting.")
        }
    }

    var foundation: Any {
        switch self {
        case .string(let v): return v
        case .number(let v): return NSNumber(value: v)
        case .bool(let v): return NSNumber(value: v)
        case .null: return NSNull()
        case .array(let v): return v.map(\.foundation)
        case .object(let v): return v.mapValues(\.foundation)
        }
    }

    var intValue: Int? {
        guard case .number(let n) = self else { return nil }
        return Int(n)
    }
}

public enum RegistryGraphics {
    public static func status(_ bottle: HSRBottle) -> FPSStatus {
        do {
            let record = try readLocalRegistry(bottle)
            let fps = record.json["FPS"]?.intValue
            guard let fps else {
                return .init(valueName: record.valueName, currentFPS: nil, patchableFrom30: false, message: "I found Star Rail's graphics settings, but I could not read the FPS value.")
            }
            return .init(
                valueName: record.valueName,
                currentFPS: fps,
                patchableFrom30: fps == 30,
                message: fps == 30
                    ? "30 FPS found. You can enable 120 FPS now."
                    : (fps == 120 ? "120 FPS is already set." : "Star Rail is currently set to \(fps) FPS.")
            )
        } catch {
            return .init(valueName: nil, currentFPS: nil, patchableFrom30: false, message: "I could not read Star Rail's FPS setting yet. Open the game once, set it to 30 FPS, fully close it, then press Refresh.")
        }
    }

    /// Fast, read-only inspection used by the UI. It parses Wine's user.reg directly
    /// and therefore never starts Wine/CrossOver during Refresh.
    public static func readLocalRegistry(_ bottle: HSRBottle) throws -> GraphicsSettingsRecord {
        let text = try String(contentsOf: userRegURL(bottle), encoding: .utf8)
        guard let parsed = parseWineUserReg(text) else {
            throw PatcherFailure("Kaiozen could not find Star Rail's saved graphics settings.")
        }
        var data = try dataFromWineHex(parsed.hex)
        while data.last == 0 { data.removeLast() }
        let object = try JSONSerialization.jsonObject(with: data)
        guard let dict = object as? [String: Any] else {
            throw PatcherFailure("Star Rail's saved graphics settings could not be read.")
        }
        return .init(valueName: parsed.name, json: try dict.mapValues(JSONValue.init(any:)))
    }

    /// Kept for diagnostics only. Normal patching does not depend on a Wine helper.
    public static func readViaCrossOver(_ bottle: HSRBottle) throws -> GraphicsSettingsRecord {
        let runner = try CrossOverRunner(bottle: bottle)
        let result = try runner.runWindows("reg.exe", arguments: ["QUERY", HSRConstants.registryKey])
        guard result.0 == 0 else { throw PatcherFailure("Kaiozen could not find Star Rail's saved graphics settings.") }
        guard let parsed = parseQuery(result.1) else { throw PatcherFailure("Kaiozen could not find Star Rail's saved graphics settings.") }
        var data = try dataFromHex(parsed.hex)
        while data.last == 0 { data.removeLast() }
        let object = try JSONSerialization.jsonObject(with: data)
        guard let dict = object as? [String: Any] else { throw PatcherFailure("Star Rail's saved graphics settings could not be read.") }
        return .init(valueName: parsed.name, json: try dict.mapValues(JSONValue.init(any:)))
    }

    /// Writes only the FPS field directly to Wine's user.reg. HSR must be closed.
    /// This avoids starting a CrossOver helper just to mutate one REG_BINARY value.
    public static func setFPS(_ fps: Int, bottle: HSRBottle) throws {
        guard !ProcessCheck.starRailRunning() else {
            throw PatcherFailure("Close Star Rail before changing the FPS setting.")
        }
        guard !ProcessCheck.bottleHasWindowsProcesses(bottle) else {
            throw PatcherFailure("Close HoYoPlay and any Windows apps in this bottle before changing the FPS setting.")
        }

        let record = try readLocalRegistry(bottle)
        let updated = GraphicsSettingsRecord(
            valueName: record.valueName,
            json: record.json.merging(["FPS": .number(Double(fps))]) { _, new in new }
        )

        let object = updated.json.mapValues(\.foundation)
        var data = try JSONSerialization.data(withJSONObject: object, options: [])
        data.append(0)

        try replaceWineHexValue(
            bottle: bottle,
            valueName: updated.valueName,
            data: data
        )

        guard (try? readLocalRegistry(bottle).json["FPS"]?.intValue) == fps else {
            throw PatcherFailure("The FPS setting was changed, but Kaiozen could not verify the saved value.")
        }
    }

    /// Removes the two WebView launch-fix values directly from user.reg.
    /// Applied while HSR is fully closed during Set Up Game, before the user-triggered launch fix is used.
    public static func removeLaunchFixValues(_ bottle: HSRBottle) throws {
        let url = userRegURL(bottle)
        let original = try String(contentsOf: url, encoding: .utf8)
        let cleaned = removeValuesFromWineUserReg(
            original,
            exactNames: [HSRConstants.webViewValue],
            prefixes: [HSRConstants.abTestPrefix]
        )
        if cleaned != original {
            try FileOps.atomicWrite(cleaned, to: url)
        }
    }

    public static func replaceWineHexValue(bottle: HSRBottle, valueName: String, data: Data) throws {
        let url = userRegURL(bottle)
        let original = try String(contentsOf: url, encoding: .utf8)
        let replacement = wineHexLines(valueName: valueName, data: data)
        guard let updated = replacingWineValue(original, valueName: valueName, replacementLines: replacement) else {
            throw PatcherFailure("Kaiozen could not find Star Rail's FPS setting to change it.")
        }
        try FileOps.atomicWrite(updated, to: url)
    }

    public static func replacingWineValue(_ text: String, valueName: String, replacementLines: [String]) -> String? {
        var lines = text.components(separatedBy: "\n")
        let sectionPrefix = #"[Software\\Cognosphere\\Star Rail]"#.lowercased()
        let needle = "\"\(valueName)\"=".lowercased()
        var inTarget = false
        var i = 0

        while i < lines.count {
            let trimmed = lines[i].trimmingCharacters(in: .whitespaces)
            let lower = trimmed.lowercased()
            if trimmed.hasPrefix("[") {
                inTarget = lower.hasPrefix(sectionPrefix)
                i += 1
                continue
            }
            guard inTarget, lower.hasPrefix(needle) else {
                i += 1
                continue
            }

            var end = i
            var continuation = trimmed.hasSuffix("\\")
            while continuation, end + 1 < lines.count {
                end += 1
                continuation = lines[end].trimmingCharacters(in: .whitespaces).hasSuffix("\\")
            }
            lines.replaceSubrange(i...end, with: replacementLines)
            return lines.joined(separator: "\n")
        }
        return nil
    }

    public static func removeValuesFromWineUserReg(_ text: String, exactNames: [String], prefixes: [String]) -> String {
        let lines = text.components(separatedBy: "\n")
        let sectionPrefix = #"[Software\\Cognosphere\\Star Rail]"#.lowercased()
        let exact = Set(exactNames.map { $0.lowercased() })
        let lowerPrefixes = prefixes.map { $0.lowercased() }
        var output: [String] = []
        var inTarget = false
        var skippingContinuation = false

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let lower = trimmed.lowercased()

            if trimmed.hasPrefix("[") {
                inTarget = lower.hasPrefix(sectionPrefix)
                skippingContinuation = false
                output.append(line)
                continue
            }

            if skippingContinuation {
                skippingContinuation = trimmed.hasSuffix("\\")
                continue
            }

            if inTarget, trimmed.hasPrefix("\"") {
                if let close = trimmed.dropFirst().firstIndex(of: "\"") {
                    let start = trimmed.index(after: trimmed.startIndex)
                    let name = String(trimmed[start..<close]).lowercased()
                    let shouldRemove = exact.contains(name) || lowerPrefixes.contains(where: { name.hasPrefix($0) })
                    if shouldRemove {
                        skippingContinuation = trimmed.hasSuffix("\\")
                        continue
                    }
                }
            }
            output.append(line)
        }
        return output.joined(separator: "\n")
    }

    public static func wineHexLines(valueName: String, data: Data, bytesPerLine: Int = 24) -> [String] {
        let bytes = data.map { String(format: "%02x", $0) }
        guard !bytes.isEmpty else { return ["\"\(valueName)\"=hex:"] }
        var lines: [String] = []
        var index = 0
        while index < bytes.count {
            let end = min(index + max(bytesPerLine, 1), bytes.count)
            let chunk = bytes[index..<end].joined(separator: ",")
            let isFirst = index == 0
            let isLast = end == bytes.count
            let prefix = isFirst ? "\"\(valueName)\"=hex:" : "  "
            lines.append(prefix + chunk + (isLast ? "" : ",\\"))
            index = end
        }
        return lines
    }

    public static func parseWineUserReg(_ text: String) -> (name: String, hex: String)? {
        let lines = text.components(separatedBy: .newlines)
        let sectionPrefix = #"[Software\\Cognosphere\\Star Rail]"#.lowercased()
        var inTargetSection = false
        var i = 0

        while i < lines.count {
            let trimmed = lines[i].trimmingCharacters(in: .whitespaces)
            let lower = trimmed.lowercased()

            if trimmed.hasPrefix("[") {
                inTargetSection = lower.hasPrefix(sectionPrefix)
                i += 1
                continue
            }

            guard inTargetSection,
                  trimmed.hasPrefix("\"") else {
                i += 1
                continue
            }

            guard let closeQuote = trimmed.dropFirst().firstIndex(of: "\"") else {
                i += 1
                continue
            }
            let nameStart = trimmed.index(after: trimmed.startIndex)
            let name = String(trimmed[nameStart..<closeQuote])
            guard name.lowercased().hasPrefix(HSRConstants.graphicsPrefix.lowercased()) else {
                i += 1
                continue
            }

            guard let equals = trimmed[closeQuote...].firstIndex(of: "=") else { return nil }
            var payload = String(trimmed[trimmed.index(after: equals)...])
            guard payload.lowercased().hasPrefix("hex:") else { return nil }
            payload.removeFirst(4)

            var combined = payload
            while combined.trimmingCharacters(in: .whitespaces).hasSuffix("\\") {
                combined = combined.trimmingCharacters(in: .whitespaces)
                combined.removeLast()
                i += 1
                guard i < lines.count else { break }
                combined += lines[i].trimmingCharacters(in: .whitespaces)
            }

            let hex = combined
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined()

            if !hex.isEmpty { return (name, hex) }
            return nil
        }
        return nil
    }

    public static func parseQuery(_ text: String) -> (name: String, hex: String)? {
        let lines = text.components(separatedBy: .newlines)
        for index in lines.indices {
            let line = lines[index].trimmingCharacters(in: .whitespaces)
            guard line.lowercased().contains(HSRConstants.graphicsPrefix.lowercased()), line.uppercased().contains("REG_BINARY") else { continue }
            let parts = line.split(whereSeparator: { $0.isWhitespace })
            guard let binaryIndex = parts.firstIndex(where: { $0.uppercased() == "REG_BINARY" }), binaryIndex > 0 else { continue }
            let name = String(parts[binaryIndex - 1])
            var chunks: [String] = []
            if binaryIndex + 1 < parts.count {
                chunks.append(contentsOf: parts[(binaryIndex + 1)...].map(String.init))
            }
            var next = index + 1
            while next < lines.count {
                let continuation = lines[next].trimmingCharacters(in: .whitespaces)
                if continuation.isEmpty { break }
                let compact = continuation.filter { !$0.isWhitespace }
                guard !compact.isEmpty, compact.allSatisfy({ $0.isHexDigit }) else { break }
                chunks.append(compact)
                next += 1
            }
            let hex = chunks.joined()
            if !name.isEmpty, !hex.isEmpty { return (name, hex) }
        }
        return nil
    }

    public static func dataFromWineHex(_ hex: String) throws -> Data {
        try dataFromHex(hex)
    }

    public static func dataFromHex(_ hex: String) throws -> Data {
        let clean = hex.filter { !$0.isWhitespace && $0 != "," }
        guard clean.count.isMultiple(of: 2) else { throw PatcherFailure("Star Rail's saved graphics data could not be read.") }
        var data = Data(capacity: clean.count / 2)
        var i = clean.startIndex
        while i < clean.endIndex {
            let j = clean.index(i, offsetBy: 2)
            guard let byte = UInt8(clean[i..<j], radix: 16) else { throw PatcherFailure("Star Rail's saved graphics data could not be read.") }
            data.append(byte)
            i = j
        }
        return data
    }

    private static func userRegURL(_ bottle: HSRBottle) -> URL {
        bottle.root.appendingPathComponent("user.reg")
    }
}
