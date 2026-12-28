import Foundation
import SwiftUIRoutes

/// Each window has its own scene record. Keep one durable copy for a cold launch.
@MainActor
final class LibrarySession {
    static let key = "libraryHistory.v1" + (ProcessInfo.processInfo.environment["MUSICAPP_TEST_SESSION"] ?? "")

    struct Record: Codable {
        let windowID: UUID
        let revision: Int
        let snapshot: RouteHistory.Snapshot

        init(_ snapshot: RouteHistory.Snapshot, after previous: Record? = nil) {
            windowID = previous?.windowID ?? UUID()
            revision = (previous?.revision ?? 0) + 1
            self.snapshot = snapshot
        }

        static func decode(_ data: Data?) -> Record? {
            guard let data else { return nil }
            let decoder = JSONDecoder()
            if let record = try? decoder.decode(Record.self, from: data) {
                return record
            }
            // Older versions saved a bare snapshot without a window identifier.
            guard let snapshot = try? decoder.decode(RouteHistory.Snapshot.self, from: data) else { return nil }
            return Record(snapshot)
        }
    }

    private let file: URL
    private let launchRecord: Record?
    private var didOpenWindow = false

    init(directory: URL = .applicationSupportDirectory, key: String = LibrarySession.key) {
        file = directory.appending(path: "com.example.MusicApp").appending(component: key + ".json")
        launchRecord = Record.decode(try? Data(contentsOf: file))
            ?? Record.decode(UserDefaults.standard.data(forKey: key))
    }

    func restore(_ sceneData: Data?) -> Record? {
        defer { didOpenWindow = true }
        guard let scene = Record.decode(sceneData) else {
            return didOpenWindow ? nil : launchRecord
        }
        // The system can return an earlier scene snapshot after a quick quit.
        if let launchRecord, launchRecord.windowID == scene.windowID, launchRecord.revision > scene.revision {
            return launchRecord
        }
        return scene
    }

    func save(_ record: Record) -> Data? {
        guard let data = try? JSONEncoder().encode(record) else { return nil }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: file, options: .atomic)
        } catch {
            // Keep scene restoration available even if the cold-launch copy fails.
            print("Could not save the library for relaunch. \(error)")
        }
        return data
    }
}
