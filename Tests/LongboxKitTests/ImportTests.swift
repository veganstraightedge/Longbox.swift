import ComicBook
import Foundation
import Testing

@testable import LongboxKit

@Suite struct ImportTests {
  private func outsideFile(_ fixture: String) throws -> URL {
    try Fixtures.copy("library/\(fixture)")
  }

  @Test func copiesACBZIntoTheInbox() throws {
    let scanned = try ScannedLibrary()
    let file = try outsideFile("Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz")
    let results = try scanned.library.importFiles([file], move: false, index: scanned.index)

    #expect(results.map(\.outcome) == [.imported])
    #expect(results[0].path == "Inbox/Sandman, The v02 001 (1989).cbz")
    #expect(FileManager.default.fileExists(atPath: file.path))
    let inboxFile = scanned.library.metadataRoot.appending(path: "Inbox/Sandman, The v02 001 (1989).cbz")
    #expect(FileManager.default.fileExists(atPath: inboxFile.path))
    #expect(try scanned.index.issue(root: "main", path: "Inbox/Sandman, The v02 001 (1989).cbz") != nil)
  }

  @Test func movesWhenAsked() throws {
    let scanned = try ScannedLibrary()
    let file = try outsideFile("Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz")
    try scanned.library.importFiles([file], move: true, index: scanned.index)
    #expect(!FileManager.default.fileExists(atPath: file.path))
  }

  @Test func convertsAReadOnlyFormatToCBZ() throws {
    let scanned = try ScannedLibrary()
    let file = try Fixtures.copy("library/Inbox/with_comicinfo.cbr")
    let renamed = file.deletingLastPathComponent().appending(path: "spider.cbr")
    try FileManager.default.moveItem(at: file, to: renamed)
    let results = try scanned.library.importFiles([renamed], move: false, index: scanned.index)

    #expect(results[0].outcome == .imported)
    #expect(results[0].path == "Inbox/spider.cbz")
    let imported = scanned.library.metadataRoot.appending(path: "Inbox/spider.cbz")
    #expect(try ComicBook(path: imported.path).info() != nil)
    #expect(FileManager.default.fileExists(atPath: renamed.path))
  }

  @Test func skipsAFileWhoseNameIsTaken() throws {
    let scanned = try ScannedLibrary()
    let file = scanned.library.metadataRoot.appending(path: "Inbox/broken.cbz")
    let copy = try Fixtures.temporaryFolder().appending(path: "broken.cbz")
    try FileManager.default.copyItem(at: file, to: copy)
    let results = try scanned.library.importFiles([copy], move: true, index: scanned.index)
    #expect(results.map(\.outcome) == [.destinationExists])
    #expect(FileManager.default.fileExists(atPath: copy.path))
  }

  @Test func skipsAFileThatIsntAComic() throws {
    let scanned = try ScannedLibrary()
    let file = try Fixtures.copy("library/Inbox/notes.txt")
    let results = try scanned.library.importFiles([file], move: false, index: scanned.index)
    #expect(results.map(\.outcome) == [.notAComic])
  }
}
