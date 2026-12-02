import Foundation
import Testing

@testable import LongboxKit

@Suite struct ScannerTests {
  private let comics = [
    "Inbox/Saga v01 001 (2012) copy.cbz",
    "Inbox/Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz",
    "Inbox/broken.cbz",
    "Inbox/with_comicinfo.cbr",
    "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz",
    "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz",
    "Publishers/Image/Saga v01 (2012)/Saga v01 003 (2012).cbz",
  ]

  private func scanned() throws -> (library: Longbox.Library, index: Longbox.Index, report: Longbox.ScanReport) {
    let library = try Longbox.Library(at: Fixtures.copy("library"))
    let index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    let report = try library.scan(into: index)
    return (library, index, report)
  }

  @Test func indexesEveryComic() throws {
    let (_, index, report) = try scanned()
    #expect(try index.issues().map(\.path).sorted() == comics)
    #expect(report.added == comics.count)
    #expect(report.updated == 0)
    #expect(report.removed == 0)
  }

  @Test func skipsScriptsAndLongboxFoldersAtAnyDepth() throws {
    let library = try Longbox.Library(at: Fixtures.copy("library"))
    let fileManager = FileManager.default
    for folder in ["Inbox/Scripts", "Inbox/_longbox-old"] {
      let destination = library.metadataRoot.appending(path: folder)
      try fileManager.createDirectory(at: destination, withIntermediateDirectories: true)
      try fileManager.copyItem(
        at: library.metadataRoot.appending(path: "Scripts/skipped.cbz"), to: destination.appending(path: "skipped.cbz"))
    }
    let root = try library.contentRoot(id: "main")
    #expect(try library.comicFiles(in: root).map(\.path).sorted() == comics)
  }

  @Test func skipsWhatIsUnchanged() throws {
    let (library, index, _) = try scanned()
    let report = try library.scan(into: index)
    #expect(report.added == 0)
    #expect(report.unchanged == comics.count)
  }

  @Test func updatesAChangedFile() throws {
    let (library, index, _) = try scanned()
    let file = library.metadataRoot.appending(path: "Inbox/broken.cbz")
    try "Still not a zip archive, but longer.\n".write(to: file, atomically: true, encoding: .utf8)
    let report = try library.scan(into: index)
    #expect(report.updated == 1)
    #expect(try index.issue(root: "main", path: "Inbox/broken.cbz")?.size == 37)
  }

  @Test func removesAFileThatIsGone() throws {
    let (library, index, _) = try scanned()
    try FileManager.default.removeItem(at: library.metadataRoot.appending(path: "Inbox/broken.cbz"))
    let report = try library.scan(into: index)
    #expect(report.removed == 1)
    #expect(try index.issue(root: "main", path: "Inbox/broken.cbz") == nil)
  }

  @Test func recordsTheScan() throws {
    let (_, index, _) = try scanned()
    #expect(try index.lastScanned(root: "main") != nil)
  }

  @Test func leavesUnreachableRootsAlone() throws {
    var library = try Longbox.Library(at: Fixtures.copy("library"))
    library.configuration.contentRoots = [
      Longbox.ContentRoot(id: "main", path: "."),
      Longbox.ContentRoot(id: "archive", path: "/Volumes/LongboxSpecNeverMounted/Longbox"),
    ]
    let index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    var offline = try Longbox.IssueDetails.read(
      library.metadataRoot.appending(path: comics[5]), root: "archive", path: comics[5])
    offline.title = "Kept while offline"
    try index.save(offline)

    let report = try library.scan(into: index)
    #expect(report.unreachableRoots == ["archive"])
    #expect(try index.issue(root: "archive", path: comics[5])?.title == "Kept while offline")
  }

  @Test func writesMarkersIntoOtherReachableRoots() throws {
    var library = try Longbox.Library(at: Fixtures.copy("library"))
    let drive = try Fixtures.temporaryFolder()
    library.configuration.contentRoots = [
      Longbox.ContentRoot(id: "main", path: "."), Longbox.ContentRoot(id: "archive", path: drive.path),
    ]
    let index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    try library.scan(into: index)
    #expect(try Longbox.ContentRootMarker(at: drive)?.rootID == "archive")
  }
}
