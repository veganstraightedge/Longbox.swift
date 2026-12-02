import Foundation
import Testing

@testable import LongboxKit

@Suite struct ProgressTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"
  private let sagaThree = "Publishers/Image/Saga v01 (2012)/Saga v01 003 (2012).cbz"

  @Test func recordsThePageReached() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.recordProgress(for: saga, page: 1, pages: 2)

    let entry = try #require(try scanned.library.progress(for: saga))
    #expect(entry.page == 1)
    #expect(entry.pages == 2)
    #expect(!entry.read)
    #expect(entry.updated != nil)
    #expect(entry.reference == saga.reference)
    #expect(FileManager.default.fileExists(atPath: scanned.library.stateFolder.appending(path: "progress/saga.yml").path))
  }

  @Test func readsAnIssueOnItsLastPage() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.recordProgress(for: saga, page: 2, pages: 2)
    #expect(try scanned.library.progress(for: saga)?.read == true)
  }

  @Test func keepsOneEntryPerIssue() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.recordProgress(for: saga, page: 1, pages: 2)
    try scanned.library.recordProgress(for: try scanned.issue(sagaThree), page: 1, pages: 1)
    try scanned.library.recordProgress(for: saga, page: 2, pages: 2)
    let entries = try scanned.library.progressEntries(series: "Saga")
    #expect(entries.count == 2)
  }

  @Test func marksAnIssueReadOrUnread() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    try scanned.library.markRead(saga, read: true)
    #expect(try scanned.library.progress(for: saga)?.read == true)
    try scanned.library.markRead(saga, read: false)
    #expect(try scanned.library.progress(for: saga)?.read == false)
  }

  @Test func hasNoProgressForAnUnopenedIssue() throws {
    let scanned = try ScannedLibrary()
    #expect(try scanned.library.progress(for: scanned.issue(sagaOne)) == nil)
  }

  @Test func answersReadSearches() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.markRead(try scanned.issue(sagaThree), read: true)
    let read = try scanned.library.search(Longbox.SearchQuery("read:yes"), in: scanned.index)
    #expect(read.map(\.path) == [sagaThree])
  }

  @Test func writesTheSpecFormat() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.recordProgress(for: try scanned.issue(sagaOne), page: 1, pages: 2)
    let yaml = try String(contentsOf: scanned.library.stateFolder.appending(path: "progress/saga.yml"), encoding: .utf8)
    #expect(yaml.hasPrefix("---\nissues:\n- ref:\n    root: main\n"))
    #expect(yaml.contains("  page: 1\n  pages: 2\n  read: false\n  updated: '"))
  }
}
