import Foundation
import Testing

@testable import LongboxKit

@Suite struct MoveTests {
  private let sandman = "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"
  private let sagaTwo = "Inbox/Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz"

  @Test func removesFoldersLeftEmpty() throws {
    let scanned = try ScannedLibrary()
    let issue = try scanned.issue(sandman)
    try scanned.library.move(issue, toRoot: "main", path: "Inbox/Sandman 001.cbz", index: scanned.index)

    let root = scanned.library.metadataRoot
    #expect(!FileManager.default.fileExists(atPath: root.appending(path: "Publishers/DC Comics").path))
    #expect(FileManager.default.fileExists(atPath: root.appending(path: "Publishers").path))
  }

  @Test func keepsTheInboxAndPublishersFolders() throws {
    let scanned = try ScannedLibrary()
    let inbox = scanned.library.metadataRoot.appending(path: "Inbox")
    for name in try FileManager.default.contentsOfDirectory(atPath: inbox.path) where name != "broken.cbz" {
      try FileManager.default.removeItem(at: inbox.appending(path: name))
    }
    try scanned.library.scan(into: scanned.index)
    let broken = try scanned.issue("Inbox/broken.cbz")
    try scanned.library.move(broken, toRoot: "main", path: "Publishers/broken.cbz", index: scanned.index)
    #expect(FileManager.default.fileExists(atPath: inbox.path))
  }

  @Test func updatesStoredPathsAfterAMove() throws {
    let scanned = try ScannedLibrary()
    let library = scanned.library
    let issue = try scanned.issue(sagaTwo)
    var list = try library.createReadingList(named: "Saga")
    list.items = [issue.reference]
    try library.save(&list)
    try library.setFavorite(issue, true)
    try library.recordProgress(for: issue, page: 1, pages: 1)

    try library.organize(index: scanned.index, dryRun: false)
    let moved = "Publishers/Image/Saga (2012)/Saga 002 (2012).cbz"
    #expect(try library.readingList(named: "Saga").items[0].path == moved)
    #expect(try library.favorites()[0].path == moved)
    #expect(try library.progressEntries(series: "Saga")[0].reference.path == moved)
  }
}
