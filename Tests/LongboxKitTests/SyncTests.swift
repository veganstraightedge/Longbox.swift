import Foundation
import Testing

@testable import LongboxKit

@Suite struct SyncTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"

  /// The fixture library, with its `Publishers/` moved to a second content root, `archive`.
  private func splitLibrary() throws -> (library: Longbox.Library, destination: URL) {
    let folder = try Fixtures.temporaryFolder()
    let root = folder.appending(path: "library")
    try FileManager.default.copyItem(at: Fixtures.url("library"), to: root)
    let drive = folder.appending(path: "drive")
    try FileManager.default.createDirectory(at: drive, withIntermediateDirectories: true)
    try FileManager.default.moveItem(at: root.appending(path: "Publishers"), to: drive.appending(path: "Publishers"))

    var library = try Longbox.Library(at: root)
    library.configuration.contentRoots = [
      Longbox.ContentRoot(id: "main", path: "."), Longbox.ContentRoot(id: "archive", path: drive.path),
    ]
    library.configuration.publishersRoot = "archive"
    try library.save()
    return (library, folder.appending(path: "backup"))
  }

  @Test func copiesTheLibraryIntoAnOpenableOne() throws {
    var (library, destination) = try splitLibrary()
    let report = try library.sync(to: destination)

    #expect(report.copied > 0)
    #expect(FileManager.default.fileExists(atPath: destination.appending(path: "Inbox/broken.cbz").path))
    #expect(FileManager.default.fileExists(atPath: destination.appending(path: "archive/\(sagaOne)").path))

    let copy = try Longbox.Library(at: destination)
    #expect(copy.id == library.id)
    #expect(
      copy.configuration.contentRoots == [
        Longbox.ContentRoot(id: "main", path: "."), Longbox.ContentRoot(id: "archive", path: "archive"),
      ])
    #expect(try Longbox.Library(at: library.metadataRoot).configuration.lastSynced != nil)
  }

  @Test func copiesOnlyWhatChanged() throws {
    var (library, destination) = try splitLibrary()
    try library.sync(to: destination)
    try "Changed.\n".write(
      to: library.metadataRoot.appending(path: "Inbox/broken.cbz"), atomically: true, encoding: .utf8)
    let report = try library.sync(to: destination)
    #expect(report.copied == 2)  // broken.cbz and _longbox.yml, restamped
    #expect(
      try String(contentsOf: destination.appending(path: "Inbox/broken.cbz"), encoding: .utf8) == "Changed.\n")
  }

  @Test func neverDeletesAtTheDestination() throws {
    var (library, destination) = try splitLibrary()
    try library.sync(to: destination)
    try FileManager.default.removeItem(at: library.metadataRoot.appending(path: "Inbox/broken.cbz"))
    try library.sync(to: destination)
    #expect(FileManager.default.fileExists(atPath: destination.appending(path: "Inbox/broken.cbz").path))
  }

  @Test func skipsAnUnreachableRoot() throws {
    var (library, destination) = try splitLibrary()
    library.configuration.contentRoots[1].path = "/Volumes/LongboxSpecNeverMounted/Longbox"
    let report = try library.sync(to: destination)
    #expect(report.unreachableRoots == ["archive"])
  }

  @Test func refusesADestinationInsideTheLibrary() throws {
    var (library, _) = try splitLibrary()
    let inside = library.metadataRoot.appending(path: "Backup")
    #expect(throws: LongboxError.destinationInsideLibrary(inside.path)) { try library.sync(to: inside) }
  }
}
