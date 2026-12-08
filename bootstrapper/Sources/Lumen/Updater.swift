import Foundation

struct UpdateManifest: Decodable {
    let CurrentVersion: String
    let Changelog: String
    let DylibURL: String
}

enum Updater {
    static let manifestURL = URL(string: "https://raw.githubusercontent.com/LumenExec/LumenInstall/refs/heads/main/version.json")!

    static func modulesDirectory() -> URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let dir = home.appendingPathComponent("Lumen/modules")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func localVersionFile() -> URL {
        modulesDirectory().appendingPathComponent("update.json")
    }

    static func localVersion() -> String? {
        guard let data = try? Data(contentsOf: localVersionFile()) else { return nil }
        return try? JSONDecoder().decode(UpdateManifest.self, from: data).CurrentVersion
    }

    static func checkAndUpdate() async throws -> Bool {
        let (data, _) = try await URLSession.shared.data(from: manifestURL)
        let manifest = try JSONDecoder().decode(UpdateManifest.self, from: data)

        if manifest.CurrentVersion == localVersion() {
            return false
        }

        guard let dylibURL = URL(string: manifest.DylibURL) else {
            throw URLError(.badURL)
        }

        let (dylibData, _) = try await URLSession.shared.data(from: dylibURL)
        let destination = modulesDirectory().appendingPathComponent("Lumen.dylib")
        try dylibData.write(to: destination, options: .atomic)
        try data.write(to: localVersionFile(), options: .atomic)

        return true
    }
}
