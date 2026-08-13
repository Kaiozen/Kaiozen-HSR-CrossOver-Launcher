import Foundation

public final class StateStore: @unchecked Sendable {
    public init() {}

    public func load() -> PatchState? {
        guard let data = try? Data(contentsOf: HSRPaths.stateFile) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(PatchState.self, from: data)
    }

    public func save(_ state: PatchState) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(state)
        try FileOps.atomicWrite(data, to: HSRPaths.stateFile)
    }

    public func remove() {
        try? FileManager.default.removeItem(at: HSRPaths.stateFile)
    }
}
