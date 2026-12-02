import Foundation
import Testing

@testable import LongboxKit

@Suite struct WatchFolderTests {
  private let comic = "library/Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"

  /// A watched folder with one comic in it, and a library to import into.
  private func watched() throws -> (watch: Longbox.WatchFolder, folder: URL, scanned: ScannedLibrary) {
    let scanned = try ScannedLibrary()
    let folder = try Fixtures.temporaryFolder()
    try FileManager.default.copyItem(at: Fixtures.url(comic), to: folder.appending(path: "Sandman 002 (1989).cbz"))
    return (Longbox.WatchFolder(library: scanned.library, folder: folder, move: true), folder, scanned)
  }

  @Test func importsAFileOnceItsSizeSettles() throws {
    var (watch, folder, scanned) = try watched()
    #expect(try watch.poll(index: scanned.index).isEmpty)
    let results = try watch.poll(index: scanned.index)
    #expect(results.map(\.outcome) == [.imported])
    #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "Sandman 002 (1989).cbz").path))
  }

  @Test func waitsWhileAFileGrows() throws {
    var (watch, folder, scanned) = try watched()
    #expect(try watch.poll(index: scanned.index).isEmpty)
    let handle = try FileHandle(forWritingTo: folder.appending(path: "Sandman 002 (1989).cbz"))
    try handle.seekToEnd()
    try handle.write(contentsOf: Data([0]))
    try handle.close()
    #expect(try watch.poll(index: scanned.index).isEmpty)
    #expect(try watch.poll(index: scanned.index).count == 1)
  }

  @Test func importsEachFileOnce() throws {
    let scanned = try ScannedLibrary()
    let folder = try Fixtures.temporaryFolder()
    try FileManager.default.copyItem(at: Fixtures.url(comic), to: folder.appending(path: "Sandman 002 (1989).cbz"))
    var watch = Longbox.WatchFolder(library: scanned.library, folder: folder, move: false)
    _ = try watch.poll(index: scanned.index)
    #expect(try watch.poll(index: scanned.index).count == 1)
    #expect(try watch.poll(index: scanned.index).isEmpty)
  }

  @Test func skipsHiddenAndPartialFiles() throws {
    var (watch, folder, scanned) = try watched()
    try FileManager.default.removeItem(at: folder.appending(path: "Sandman 002 (1989).cbz"))
    for name in [".Hidden.cbz", ".partial/Hidden 2.cbz", "Sandman.part", "Sandman.crdownload", "Sandman.tmp", "Sandman.!qB"]
    {
      let file = folder.appending(path: name)
      try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try FileManager.default.copyItem(at: Fixtures.url(comic), to: file)
    }
    _ = try watch.poll(index: scanned.index)
    #expect(try watch.poll(index: scanned.index).isEmpty)
  }

  @Test func looksInFoldersInTheFolder() throws {
    var (watch, folder, scanned) = try watched()
    try FileManager.default.createDirectory(at: folder.appending(path: "Sandman"), withIntermediateDirectories: true)
    try FileManager.default.moveItem(
      at: folder.appending(path: "Sandman 002 (1989).cbz"), to: folder.appending(path: "Sandman/Sandman 002 (1989).cbz"))
    _ = try watch.poll(index: scanned.index)
    #expect(try watch.poll(index: scanned.index).count == 1)
  }

  @Test func pollsEveryIntervalWithTheWaitGiven() async throws {
    let (watch, _, scanned) = try watched()
    var watching = watch
    var waits: [Int] = []
    var imported: [Longbox.ImportResult] = []
    try await watching.run(index: scanned.index, interval: 7, polls: 3) {
      waits.append($0)
    } onResults: {
      imported += $0
    }
    #expect(waits == [7, 7])
    #expect(imported.map(\.outcome) == [.imported])
  }
}
