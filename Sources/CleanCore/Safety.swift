import Foundation

/// Hard denylist of irreplaceable user data. Every delete/trash path checks this first,
/// so the cleaners can never select important data — the user keeps manual control via Finder.
public enum Safety {
    static func protectedRoots() -> [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        func h(_ p: String) -> URL { home.appendingPathComponent(p) }
        return [
            h("Library/Application Support/MobileSync"),   // iPhone / iPad backups
            h("Library/Mail"),
            h("Library/Messages"),
            h("Library/Keychains"),
            h("Library/Application Support/AddressBook"),
            h("Library/Mobile Documents"),                 // iCloud Drive
            h("Pictures"),                                 // Photos library lives here
            h("Documents"), h("Desktop"), h("Movies"), h("Music"),
        ]
    }

    /// True if `url` is (or sits inside) protected data, or *looks* irreplaceable by name —
    /// so even something already dragged into Trash won't be permanently emptied by us.
    public static func shouldProtect(_ url: URL) -> Bool {
        let p = url.standardizedFileURL.path
        if protectedRoots().contains(where: {
            let r = $0.standardizedFileURL.path
            return p == r || p.hasPrefix(r + "/")
        }) { return true }

        let n = url.lastPathComponent.lowercased()
        return n.hasSuffix(".photoslibrary") || n.hasSuffix(".sparsebundle")
            || n == "backup" || n.contains("mobilesync")
    }
}
