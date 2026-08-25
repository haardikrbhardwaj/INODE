import Foundation
import Testing
@testable import CleanCore

@Test func protectsBackupsAndImportantByPathAndName() {
    let home = FileManager.default.homeDirectoryForCurrentUser
    #expect(Safety.shouldProtect(home.appendingPathComponent("Library/Application Support/MobileSync/Backup/abc")))
    #expect(Safety.shouldProtect(home.appendingPathComponent("Pictures/My Photos.photoslibrary")))
    #expect(Safety.shouldProtect(URL(fileURLWithPath: "/somewhere/iOS Backup.sparsebundle")))
    // ordinary cache is NOT protected
    #expect(!Safety.shouldProtect(home.appendingPathComponent("Library/Caches/com.foo.bar")))
}

@Test func cleanRefusesToTrashProtectedItems() throws {
    let fm = FileManager.default
    let dir = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("cleanmac-safety-\(UUID())")
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: dir) }

    let junk = dir.appendingPathComponent("cache.tmp")
    let backup = dir.appendingPathComponent("Backup")        // name-protected
    try Data(count: 1000).write(to: junk)
    try Data(count: 2000).write(to: backup)

    let cat = JunkCategory(name: "t", url: dir, size: 3000, items: 2)
    let freed = Cleaner.clean(cat)

    #expect(freed == 1000)                          // only the junk counted
    #expect(!fm.fileExists(atPath: junk.path))      // junk trashed
    #expect(fm.fileExists(atPath: backup.path))     // backup left untouched
}
