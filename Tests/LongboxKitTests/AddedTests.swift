import Foundation
import Testing

@testable import LongboxKit

/// When each issue was first seen, kept in the index's `added` column.
@Suite struct AddedTests {
  private let sagaTwo = "Inbox/Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz"

  @Test func notesWhenAnIssueIsFirstSeen() throws {
    let before = Date().timeIntervalSince1970 - 1
    let scanned = try ScannedLibrary()
    let added = try #require(try scanned.issue("Inbox/broken.cbz").added)
    #expect(added >= before)
    #expect(added <= Date().timeIntervalSince1970 + 1)
  }

  @Test func keepsItWhenTheFileChanges() throws {
    let scanned = try ScannedLibrary()
    let added = try scanned.issue("Inbox/broken.cbz").added
    Thread.sleep(forTimeInterval: 1.1)
    try "Changed.\n".write(
      to: scanned.library.metadataRoot.appending(path: "Inbox/broken.cbz"), atomically: true, encoding: .utf8)
    try scanned.library.scan(into: scanned.index)
    #expect(try scanned.issue("Inbox/broken.cbz").added == added)
  }

  @Test func keepsItWhenTheFileMoves() throws {
    let scanned = try ScannedLibrary()
    let issue = try scanned.issue(sagaTwo)
    Thread.sleep(forTimeInterval: 1.1)
    try scanned.library.move(issue, toRoot: "main", path: "Inbox/Saga 002.cbz", index: scanned.index)
    #expect(try scanned.issue("Inbox/Saga 002.cbz").added == issue.added)
  }

  @Test func keepsItWhenAnotherAppMovesTheFileWithinItsRoot() throws {
    let scanned = try ScannedLibrary()
    let issue = try scanned.issue(sagaTwo)
    Thread.sleep(forTimeInterval: 1.1)
    let root = scanned.library.metadataRoot
    try FileManager.default.createDirectory(at: root.appending(path: "Inbox/Saga"), withIntermediateDirectories: true)
    try FileManager.default.moveItem(at: root.appending(path: sagaTwo), to: root.appending(path: "Inbox/Saga/Saga 2.cbz"))

    let report = try scanned.library.scan(into: scanned.index)
    #expect(report.added == 1)
    #expect(report.removed == 1)
    #expect(try scanned.issue("Inbox/Saga/Saga 2.cbz").added == issue.added)
  }

  @Test func addsTheColumnToAnOlderIndex() throws {
    let url = try Fixtures.temporaryFolder().appending(path: "index.sqlite3")
    var old = Longbox.IssueDetails(
      root: "main", path: "Inbox/Old.cbz", size: 1, modified: 1_700_000_000, fingerprint: "abc", format: "cbz",
      metadataSource: .filename)
    old.series = "Old"
    try Longbox.Index(at: url).save(old)
    // An index from before `added`.
    try SQLiteDatabase(path: url.path).execute("ALTER TABLE issues DROP COLUMN added")

    let index = try Longbox.Index(at: url)
    #expect(try index.issue(root: "main", path: "Inbox/Old.cbz")?.added == 1_700_000_000)
    #expect(try index.fullTextMatches("old") == 1)
  }
}
