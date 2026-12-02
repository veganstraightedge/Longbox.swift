import Foundation
import Testing

@testable import LongboxKit

@Suite struct ResolvingTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"
  private let sagaOneCopy = "Inbox/Saga v01 001 (2012) copy.cbz"
  private let sagaThree = "Publishers/Image/Saga v01 (2012)/Saga v01 003 (2012).cbz"
  private let sandman = "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"

  @Test func findsAnIssueByItsMetadataID() throws {
    let library = try ScannedLibrary()
    let reference = Longbox.IssueReference(
      root: "main", path: "Gone/Saga.cbz", identifiers: Longbox.MetadataIdentifiers(grandComicsDatabase: "1003"))
    #expect(try library.index.resolve(reference)?.path == sagaThree)
  }

  @Test func prefersTheSamePathAmongMatches() throws {
    let library = try ScannedLibrary()
    var reference = try library.issue(sagaOne).reference
    #expect(try library.index.resolve(reference)?.path == sagaOne)
    reference.path = sagaOneCopy
    #expect(try library.index.resolve(reference)?.path == sagaOneCopy)
  }

  @Test func findsAMovedIssueByItsFingerprint() throws {
    let library = try ScannedLibrary()
    var reference = try library.issue(sandman).reference
    reference.path = "Inbox/Sandman 001.cbz"
    #expect(try library.index.resolve(reference)?.path == sandman)
  }

  @Test func needsTheSizeToMatchTheFingerprint() throws {
    let library = try ScannedLibrary()
    var reference = try library.issue(sandman).reference
    reference.path = nil
    reference.size = 1
    #expect(try library.index.resolve(reference) == nil)
  }

  @Test func findsAnIssueByItsPath() throws {
    let library = try ScannedLibrary()
    let reference = Longbox.IssueReference(root: "main", path: sandman)
    #expect(try library.index.resolve(reference)?.path == sandman)
  }

  @Test func findsNothingForAMissingIssue() throws {
    let library = try ScannedLibrary()
    let reference = Longbox.IssueReference(root: "main", path: "Inbox/Gone.cbz", size: 3, fingerprint: "abc")
    #expect(try library.index.resolve(reference) == nil)
  }
}
