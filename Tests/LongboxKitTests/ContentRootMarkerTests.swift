import Foundation
import Testing

@testable import LongboxKit

@Suite struct ContentRootMarkerTests {
  /// A library at `library/` whose `archive` root is the reachable folder `drive/`.
  private func splitLibrary() throws -> (library: Longbox.Library, drive: URL) {
    let folder = try Fixtures.temporaryFolder()
    var library = try Longbox.Library.create(at: folder.appending(path: "library"))
    let drive = folder.appending(path: "drive")
    try FileManager.default.createDirectory(at: drive, withIntermediateDirectories: true)
    library.configuration.contentRoots = [
      Longbox.ContentRoot(id: "main", path: "."), Longbox.ContentRoot(id: "archive", path: drive.path),
    ]
    library.configuration.publishersRoot = "archive"
    try library.save()
    try FileManager.default.createDirectory(
      at: library.stateFolder.appending(path: "lists"), withIntermediateDirectories: true)
    try "name: Summer\n".write(
      to: library.stateFolder.appending(path: "lists/summer.yml"), atomically: true, encoding: .utf8)
    return (library, drive)
  }

  @Test func writesAMarkerAndBackupIntoOtherRoots() throws {
    let (library, drive) = try splitLibrary()
    try library.refreshMarkersAndBackups()

    let marker = try Longbox.ContentRootMarker(at: drive)
    #expect(marker?.libraryID == library.id)
    #expect(marker?.rootID == "archive")
    #expect(marker?.created != nil)

    let backup = drive.appending(path: "_longbox-backup")
    #expect(FileManager.default.fileExists(atPath: backup.appending(path: "_longbox.yml").path))
    #expect(FileManager.default.fileExists(atPath: backup.appending(path: "_longbox/lists/summer.yml").path))
  }

  @Test func leavesTheMetadataRootAlone() throws {
    let (library, _) = try splitLibrary()
    try library.refreshMarkersAndBackups()
    #expect(!FileManager.default.fileExists(atPath: library.metadataRoot.appending(path: "_longbox-content.yml").path))
    #expect(!FileManager.default.fileExists(atPath: library.metadataRoot.appending(path: "_longbox-backup").path))
  }

  @Test func keepsAnExistingMarker() throws {
    let (library, drive) = try splitLibrary()
    try library.refreshMarkersAndBackups()
    let first = try Longbox.ContentRootMarker(at: drive)
    try library.refreshMarkersAndBackups()
    #expect(try Longbox.ContentRootMarker(at: drive) == first)
  }

  @Test func refreshesTheBackup() throws {
    let (library, drive) = try splitLibrary()
    try library.refreshMarkersAndBackups()
    try FileManager.default.removeItem(at: library.stateFolder.appending(path: "lists/summer.yml"))
    try library.refreshMarkersAndBackups()
    let backup = drive.appending(path: "_longbox-backup/_longbox/lists/summer.yml")
    #expect(!FileManager.default.fileExists(atPath: backup.path))
  }

  @Test func noMarkerIsNil() throws {
    #expect(try Longbox.ContentRootMarker(at: Fixtures.temporaryFolder()) == nil)
  }
}
