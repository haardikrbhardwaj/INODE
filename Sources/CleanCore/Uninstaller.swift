import Foundation

public struct InstalledApp: Identifiable, Sendable {
    public var id: String { url.path }
    public let name: String
    public let url: URL
    public let bundleID: String?
    public let appSize: Int64
    public let leftovers: [URL]
    public let leftoverSize: Int64
    public var total: Int64 { appSize + leftoverSize }
}

public enum Uninstaller {
    static func appDirs() -> [URL] {
        [URL(fileURLWithPath: "/Applications"),
         FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications")]
    }

    /// Where an app scatters its support files. Pure (no FS) so it's testable; scan filters by existence.
    static func leftoverCandidates(bundleID: String?, name: String, home: URL) -> [URL] {
        var c: [String] = []
        if let id = bundleID {
            c += ["Library/Caches/\(id)", "Library/Preferences/\(id).plist",
                  "Library/Containers/\(id)", "Library/Application Support/\(id)",
                  "Library/Saved Application State/\(id).savedState",
                  "Library/HTTPStorages/\(id)", "Library/Group Containers/\(id)"]
        }
        c += ["Library/Application Support/\(name)", "Library/Logs/\(name)", "Library/Caches/\(name)"]
        return c.map { home.appendingPathComponent($0) }
    }

    public static func installedApps() -> [InstalledApp] {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        var apps: [InstalledApp] = []
        for dir in appDirs() {
            let items = (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
            for url in items where url.pathExtension == "app" {
                let name = url.deletingPathExtension().lastPathComponent
                let bundleID = Bundle(url: url)?.bundleIdentifier
                let appSize = Cleaner.dirSize(url).bytes
                let leftovers = leftoverCandidates(bundleID: bundleID, name: name, home: home)
                    .filter { fm.fileExists(atPath: $0.path) && !Safety.shouldProtect($0) }
                let leftoverSize = leftovers.reduce(Int64(0)) { $0 + Cleaner.dirSize($1).bytes }
                apps.append(InstalledApp(name: name, url: url, bundleID: bundleID,
                                         appSize: appSize, leftovers: leftovers, leftoverSize: leftoverSize))
            }
        }
        return apps.sorted { $0.total > $1.total }
    }

    /// Trashes the .app plus every leftover. Recoverable. Reports real bytes via progress.
    @discardableResult
    public static func uninstall(_ app: InstalledApp,
                                 progress: (@Sendable (Int64, Int64) -> Void)? = nil) -> Int64 {
        let targets = [app.url] + app.leftovers
        let sized = targets.map { ($0, Cleaner.dirSize($0).bytes) }
        let total = sized.reduce(Int64(0)) { $0 + $1.1 }
        var freed: Int64 = 0
        for (u, bytes) in sized {
            if Safety.shouldProtect(u) { continue }   // never trash protected data, even as a "leftover"
            if (try? FileManager.default.trashItem(at: u, resultingItemURL: nil)) != nil {
                freed += bytes; progress?(freed, total)
            }
        }
        return freed
    }
}
