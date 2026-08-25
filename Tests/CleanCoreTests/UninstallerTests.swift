import Foundation
import Testing
@testable import CleanCore

@Test func leftoverCandidatesCoverBundleAndName() {
    let home = URL(fileURLWithPath: "/Users/x")
    let c = Uninstaller.leftoverCandidates(bundleID: "com.acme.app", name: "Acme", home: home)
        .map { $0.path }

    #expect(c.contains("/Users/x/Library/Preferences/com.acme.app.plist"))
    #expect(c.contains("/Users/x/Library/Containers/com.acme.app"))
    #expect(c.contains("/Users/x/Library/Application Support/Acme"))
    // no bundle id → only name-based paths, no crash
    #expect(Uninstaller.leftoverCandidates(bundleID: nil, name: "Acme", home: home).count == 3)
}
