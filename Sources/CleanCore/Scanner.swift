import Foundation

public struct ScannedFile: Sendable {
    public let url: URL
    public let size: Int64
    public let modified: Date
}

public enum Scanner {
    /// Largest `limit` files under `root`, biggest first.
    /// FileManager.enumerator does the walking; we keep a running top-N.
    // ponytail: full sort of results, not a heap. Fine for limit<1000; swap to a bounded heap if limit grows.
    public static func largestFiles(under root: URL, limit: Int = 50) -> [ScannedFile] {
        let keys: [URLResourceKey] = [.fileSizeKey, .contentModificationDateKey, .isRegularFileKey]
        guard let e = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles],
            errorHandler: { _, _ in true }  // skip unreadable, keep going
        ) else { return [] }

        var found: [ScannedFile] = []
        for case let url as URL in e {
            guard let v = try? url.resourceValues(forKeys: Set(keys)),
                  v.isRegularFile == true,
                  let size = v.fileSize else { continue }
            found.append(ScannedFile(url: url, size: Int64(size),
                                     modified: v.contentModificationDate ?? .distantPast))
        }
        return Array(found.sorted { $0.size > $1.size }.prefix(limit))
    }

    public static func human(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}
