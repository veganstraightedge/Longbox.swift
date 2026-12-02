import Foundation
import Testing

@testable import LongboxKit

@Suite struct PublisherLearningTests {
  /// The fixture library with the single-page Sandman comic copied into `Inbox/` under each of `names`.
  private func library(withInbox names: [String]) throws -> ScannedLibrary {
    let scanned = try ScannedLibrary()
    let source = scanned.library.metadataRoot.appending(
      path: "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz")
    for name in names {
      let copy = scanned.library.metadataRoot.appending(path: "Inbox/\(name)")
      try FileManager.default.copyItem(at: source, to: copy)
      try "\(name)\n".write(to: copy, atomically: true, encoding: .utf8)
    }
    try scanned.library.scan(into: scanned.index)
    return scanned
  }

  private func destination(of name: String, in scanned: ScannedLibrary) throws -> String? {
    let moves = try scanned.library.organize(index: scanned.index, dryRun: true)
    return moves.first { $0.issue.path == "Inbox/\(name)" }?.destination.path
  }

  @Test func learnsThePublisherOfAnExistingSeriesFolder() throws {
    let scanned = try library(withInbox: ["sandman, the v02 002 (1989).cbz"])
    #expect(
      try destination(of: "sandman, the v02 002 (1989).cbz", in: scanned)
        == "Publishers/DC Comics/sandman, The v02 (1989)/sandman, The v02 002 (1989).cbz")
  }

  @Test func findsAKnownPublisherAsAWholeWordInTheName() throws {
    let scanned = try library(withInbox: ["Batman 001 (2016) DC.cbz", "Batman 002 (2016) DCX.cbz"])
    #expect(try destination(of: "Batman 001 (2016) DC.cbz", in: scanned)?.hasPrefix("Publishers/DC Comics/") == true)
    #expect(try destination(of: "Batman 002 (2016) DCX.cbz", in: scanned)?.hasPrefix("Inbox/") == true)
  }

  @Test func doesntMakeANewPublisherFromAnUnknownBracket() throws {
    let scanned = try library(withInbox: ["Grimm Fairy Tales [Zenescope] 001 (2005).cbz"])
    #expect(
      try destination(of: "Grimm Fairy Tales [Zenescope] 001 (2005).cbz", in: scanned)?.hasPrefix("Inbox/") == true)
  }
}
