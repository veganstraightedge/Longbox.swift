import Foundation
import Testing

@testable import LongboxKit

@Suite struct LibraryLocationTests {
  private let sandman = "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"

  @Test func findsAFilesRootAndPath() throws {
    let scanned = try ScannedLibrary()
    let file = scanned.library.metadataRoot.appending(path: sandman)
    let location = try #require(scanned.library.location(of: file))
    #expect(location.root.id == "main")
    #expect(location.path == sandman)
  }

  @Test func findsNothingOutsideTheLibrary() throws {
    let scanned = try ScannedLibrary()
    #expect(scanned.library.location(of: URL(filePath: "/tmp/elsewhere.cbz")) == nil)
  }

  @Test func findsTheIndexedIssueOfAFile() throws {
    let scanned = try ScannedLibrary()
    let file = scanned.library.metadataRoot.appending(path: sandman)
    #expect(try scanned.library.issue(atFile: file, index: scanned.index).id != nil)
  }

  @Test func refusesAFileOutsideTheLibrary() throws {
    let scanned = try ScannedLibrary()
    let file = URL(filePath: "/tmp/elsewhere.cbz")
    #expect(throws: LongboxError.notInLibrary("/tmp/elsewhere.cbz")) {
      try scanned.library.issue(atFile: file, index: scanned.index)
    }
  }
}
