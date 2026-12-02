import Foundation
import Synchronization
import Testing

@testable import LongboxKit

@Suite struct ScanProgressTests {
  private func fresh() throws -> (library: Longbox.Library, index: Longbox.Index) {
    let library = try Longbox.Library(at: Fixtures.copy("library"))
    let index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    return (library, index)
  }

  @Test func reportsProgressBatchByBatch() async throws {
    let (library, index) = try fresh()
    let seen = Mutex<[Longbox.ScanProgress]>([])
    let report = try await library.scan(into: index, covers: false, batchSize: 3) { progress in
      seen.withLock { $0.append(progress) }
    }
    let progress = seen.withLock { $0 }
    #expect(report.added == 7)
    #expect(progress.map(\.scanned) == [3, 6, 7])
    #expect(progress.allSatisfy { $0.total == 7 })
  }

  @Test func stopsWhenCancelledKeepingWhatItScanned() async throws {
    let outcome = try await Task {
      let (library, index) = try fresh()
      do {
        try await library.scan(into: index, covers: false, batchSize: 2) { _ in
          withUnsafeCurrentTask { $0?.cancel() }
        }
        return (cancelled: false, indexed: try index.issues().count, scanned: try index.lastScanned(root: "main"))
      } catch is CancellationError {
        return (cancelled: true, indexed: try index.issues().count, scanned: try index.lastScanned(root: "main"))
      }
    }.value
    #expect(outcome.cancelled)
    #expect(outcome.indexed == 2)
    #expect(outcome.scanned == nil)
  }

  @Test func scansTheSameAsTheWholeScan() async throws {
    let (library, index) = try fresh()
    try await library.scan(into: index, covers: false, batchSize: 2) { _ in }
    #expect(try library.scan(into: index, covers: false).unchanged == 7)
  }

  @Test func removesCoversOfFilesThatAreGone() throws {
    let (library, index) = try fresh()
    try library.scan(into: index)
    let broken = try #require(
      try index.issue(root: "main", path: "Inbox/Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz"))
    let cover = index.coverURL(fingerprint: broken.fingerprint)
    #expect(FileManager.default.fileExists(atPath: cover.path))

    try FileManager.default.removeItem(at: library.metadataRoot.appending(path: broken.path))
    let report = try library.scan(into: index)
    #expect(report.coversRemoved == 1)
    #expect(!FileManager.default.fileExists(atPath: cover.path))
  }

  @Test func keepsCoversOfUnreachableRoots() throws {
    var (library, index) = try fresh()
    try library.scan(into: index)
    let sandman = try #require(
      try index.issue(root: "main", path: "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"))
    #expect(FileManager.default.fileExists(atPath: index.coverURL(fingerprint: sandman.fingerprint).path))
    var offline = sandman
    offline.root = "archive"
    try index.save(offline)
    try index.remove(root: "main", path: sandman.path)
    library.configuration.contentRoots.append(
      Longbox.ContentRoot(id: "archive", path: "/Volumes/LongboxSpecNeverMounted/Longbox"))
    try FileManager.default.removeItem(at: library.metadataRoot.appending(path: sandman.path))

    try library.scan(into: index)
    #expect(FileManager.default.fileExists(atPath: index.coverURL(fingerprint: sandman.fingerprint).path))
  }
}
