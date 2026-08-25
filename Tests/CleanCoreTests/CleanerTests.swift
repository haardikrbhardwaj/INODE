import Foundation
import Testing
@testable import CleanCore

@Test func cleanTrashesChildrenAndReportsFreed() throws {
    let fm = FileManager.default
    let dir = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("cleanmac-junk-\(UUID())")
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: dir) }

    try Data(count: 3000).write(to: dir.appendingPathComponent("a.log"))
    try Data(count: 2000).write(to: dir.appendingPathComponent("b.log"))

    let cat = JunkCategory(name: "t", url: dir, size: 5000, items: 2)
    let freed = Cleaner.clean(cat)

    #expect(freed == 5000)
    // children were trashed, so the dir is now empty
    #expect(try fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil).isEmpty)
}

@Test func emptyContentsPermanentlyDeletesAndReportsFreed() throws {
    let fm = FileManager.default
    let dir = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("cleanmac-empty-\(UUID())")
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: dir) }

    try Data(count: 4000).write(to: dir.appendingPathComponent("x"))
    let freed = Cleaner.emptyContents(of: dir)

    #expect(freed == 4000)
    #expect(try fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil).isEmpty)
}
