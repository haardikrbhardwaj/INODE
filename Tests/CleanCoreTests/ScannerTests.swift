import Foundation
import Testing
@testable import CleanCore

@Test func findsLargestFirst() throws {
    let tmp = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("cleanmac-test-\(UUID())")
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    try Data(count: 100).write(to: tmp.appendingPathComponent("small"))
    try Data(count: 5000).write(to: tmp.appendingPathComponent("big"))

    let result = Scanner.largestFiles(under: tmp, limit: 10)
    #expect(result.count == 2)
    #expect(result.first?.size == 5000)          // biggest first
    #expect(result.first?.url.lastPathComponent == "big")
}
