import Foundation

public struct JunkCategory: Sendable, Identifiable {
    public let id = UUID()
    public let name: String
    public let url: URL
    public let size: Int64
    public let items: Int
}

public enum Cleaner {
    /// User-level junk dirs. All recoverable-via-Trash, no Full Disk Access needed.
    static func locations() -> [(String, URL)] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            ("User Caches", home.appendingPathComponent("Library/Caches")),
            ("Logs",        home.appendingPathComponent("Library/Logs")),
            ("Saved App State", home.appendingPathComponent("Library/Saved Application State")),
        ]
    }

    /// Heavy dev/system caches — the bulk of macOS "System Data". All re-downloadable/rebuilt,
    /// so safe to remove. Non-existent paths are skipped by the scan.
    static func deepLocations() -> [(String, URL)] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        func h(_ p: String) -> URL { home.appendingPathComponent(p) }
        return [
            ("Xcode DerivedData",       h("Library/Developer/Xcode/DerivedData")),
            ("Xcode iOS DeviceSupport", h("Library/Developer/Xcode/iOS DeviceSupport")),
            ("Simulator Caches",        h("Library/Developer/CoreSimulator/Caches")),
            ("Gradle Caches",           h(".gradle/caches")),
            ("npm Cache",               h(".npm/_cacache")),
            ("Yarn Cache",              h("Library/Caches/Yarn")),
            ("CocoaPods Cache",         h("Library/Caches/CocoaPods")),
            ("Homebrew Downloads",      h("Library/Caches/Homebrew")),
            ("Go Build Cache",          h("Library/Caches/go-build")),
            ("Pub Cache",               h(".pub-cache")),
        ]
    }

    public static func scan(deep: Bool = false) -> [JunkCategory] {
        (deep ? deepLocations() : locations()).compactMap { name, url in
            guard FileManager.default.fileExists(atPath: url.path) else { return nil }
            let (bytes, count) = dirSize(url)
            guard bytes > 0 else { return nil }
            return JunkCategory(name: name, url: url, size: bytes, items: count)
        }
    }

    /// Moves each child of the category dir to Trash. Returns bytes freed.
    /// trashItem, never delete — mistakes stay recoverable.
    /// `progress(done, total)` fires after each item so the UI can animate real bytes.
    @discardableResult
    public static func clean(_ c: JunkCategory,
                             progress: (@Sendable (Int64, Int64) -> Void)? = nil) -> Int64 {
        remove(in: c.url, progress: progress) {
            try FileManager.default.trashItem(at: $0, resultingItemURL: nil)
        }
    }

    public static func trashURL() -> URL? {
        try? FileManager.default.url(for: .trashDirectory, in: .userDomainMask,
                                     appropriateFor: nil, create: false)
    }

    public static func trashSize() -> Int64 {
        guard let t = trashURL() else { return 0 }
        return dirSize(t).bytes
    }

    /// Permanently deletes Trash contents — this is what actually reclaims disk. Returns bytes freed.
    @discardableResult
    public static func emptyTrash(progress: (@Sendable (Int64, Int64) -> Void)? = nil) -> Int64 {
        guard let t = trashURL() else { return 0 }
        return emptyContents(of: t, progress: progress)
    }

    /// Deletes every child of `dir` (permanent). Factored out so it's testable on a temp dir.
    @discardableResult
    static func emptyContents(of dir: URL,
                              progress: (@Sendable (Int64, Int64) -> Void)? = nil) -> Int64 {
        remove(in: dir, progress: progress) { try FileManager.default.removeItem(at: $0) }
    }

    /// Shared remove loop for clean (→Trash) and empty (permanent). Sizes children once,
    /// reports (done, total) after each, so progress is real bytes not a fake spinner.
    private static func remove(in dir: URL,
                               progress: (@Sendable (Int64, Int64) -> Void)?,
                               op: (URL) throws -> Void) -> Int64 {
        let children = (try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: nil)) ?? []
        let sized = children.map { ($0, dirSize($0).bytes) }
        let total = sized.reduce(Int64(0)) { $0 + $1.1 }
        var freed: Int64 = 0
        for (child, bytes) in sized {
            if Safety.shouldProtect(child) { continue }   // never touch irreplaceable data
            if (try? op(child)) != nil { freed += bytes; progress?(freed, total) }
        }
        return freed
    }

    static func dirSize(_ url: URL) -> (bytes: Int64, count: Int) {
        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        if !isDir.boolValue {
            let s = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            return (Int64(s), 1)
        }
        guard let e = FileManager.default.enumerator(
            at: url, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey],
            options: [], errorHandler: { _, _ in true }) else { return (0, 0) }
        var bytes: Int64 = 0, count = 0
        for case let f as URL in e {
            let v = try? f.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
            if v?.isRegularFile == true { bytes += Int64(v?.fileSize ?? 0); count += 1 }
        }
        return (bytes, count)
    }
}
