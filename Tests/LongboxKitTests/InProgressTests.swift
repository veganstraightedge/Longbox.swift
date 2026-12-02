import Foundation
import Testing

@testable import LongboxKit

@Suite struct InProgressTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"
  private let sagaThree = "Publishers/Image/Saga v01 (2012)/Saga v01 003 (2012).cbz"
  private let sandman = "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"

  @Test func findsIssuesLeftPastTheFirstPageAndNotRead() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.recordProgress(for: try scanned.issue(sagaOne), page: 2, pages: 3)
    try scanned.library.recordProgress(for: try scanned.issue(sagaThree), page: 1, pages: 3)
    try scanned.library.recordProgress(for: try scanned.issue(sandman), page: 3, pages: 3)
    #expect(try scanned.library.inProgressIssues(in: scanned.index).map(\.path) == [sagaOne])
  }

  @Test func listsTheMostRecentlyReadFirst() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.recordProgress(for: try scanned.issue(sagaOne), page: 2, pages: 3)
    Thread.sleep(forTimeInterval: 1.1)
    try scanned.library.recordProgress(for: try scanned.issue(sandman), page: 2, pages: 5)
    #expect(try scanned.library.inProgressIssues(in: scanned.index).map(\.path) == [sandman, sagaOne])
  }

  @Test func hasNoneAtFirst() throws {
    let scanned = try ScannedLibrary()
    #expect(try scanned.library.inProgressIssues(in: scanned.index).isEmpty)
  }
}
