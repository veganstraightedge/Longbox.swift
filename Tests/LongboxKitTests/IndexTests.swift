import Foundation
import Testing

@testable import LongboxKit

@Suite struct IndexTests {
  private let sagaPath = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"

  private func index() throws -> Longbox.Index {
    try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index/index.sqlite3"))
  }

  private func saga() throws -> Longbox.IssueDetails {
    try Longbox.IssueDetails.read(Fixtures.url("library/\(sagaPath)"), root: "main", path: sagaPath)
  }

  @Test func storesAndReadsIssueDetails() throws {
    let index = try index()
    let saga = try saga()
    try index.save(saga)

    var stored = try #require(try index.issue(root: "main", path: sagaPath))
    #expect(stored.id != nil)
    #expect(stored.added != nil)
    stored.id = nil
    stored.added = nil
    #expect(stored == saga)
  }

  @Test func replacesTheRowForTheSamePath() throws {
    let index = try index()
    var saga = try saga()
    try index.save(saga)
    let id = try index.issue(root: "main", path: sagaPath)?.id
    saga.title = "Chapter Two"
    try index.save(saga)

    #expect(try index.issues().count == 1)
    #expect(try index.issue(root: "main", path: sagaPath)?.title == "Chapter Two")
    #expect(try index.issue(root: "main", path: sagaPath)?.id == id)
  }

  @Test func removesAnIssue() throws {
    let index = try index()
    try index.save(saga())
    try index.remove(root: "main", path: sagaPath)
    #expect(try index.issues().isEmpty)
  }

  @Test func keepsTheFullTextIndexInStep() throws {
    let index = try index()
    var saga = try saga()
    try index.save(saga)
    #expect(try index.fullTextMatches("soldiers") == 1)

    saga.summary = "A family on the run."
    try index.save(saga)
    #expect(try index.fullTextMatches("soldiers") == 0)
    #expect(try index.fullTextMatches("family") == 1)

    try index.remove(root: "main", path: sagaPath)
    #expect(try index.fullTextMatches("family") == 0)
  }

  @Test func recordsScans() throws {
    let index = try index()
    let date = Longbox.Timestamp.date(from: "2026-12-02T09:00:00Z")!
    try index.recordScan(of: Longbox.ContentRoot(id: "main", path: "."), at: date)
    #expect(try index.lastScanned(root: "main") == date)
    #expect(try index.lastScanned(root: "archive") == nil)
  }

  @Test func listsIssuesByRoot() throws {
    let index = try index()
    var saga = try saga()
    try index.save(saga)
    saga.root = "archive"
    try index.save(saga)
    #expect(try index.issues(root: "archive").map(\.root) == ["archive"])
    #expect(try index.issues().count == 2)
  }

  @Test func reopensAnExistingIndex() throws {
    let url = try Fixtures.temporaryFolder().appending(path: "index.sqlite3")
    try Longbox.Index(at: url).save(saga())
    #expect(try Longbox.Index(at: url).issues().count == 1)
  }

  @Test func livesInTheXDGDataFolder() {
    let url = Longbox.Index.defaultURL(libraryID: "abc", environment: ["XDG_DATA_HOME": "/data"])
    #expect(url.path == "/data/longbox/abc/index.sqlite3")
  }

  @Test func livesInLocalShareByDefault() {
    let url = Longbox.Index.defaultURL(libraryID: "abc", environment: ["HOME": "/Users/reader"])
    #expect(url.path == "/Users/reader/.local/share/longbox/abc/index.sqlite3")
  }
}
