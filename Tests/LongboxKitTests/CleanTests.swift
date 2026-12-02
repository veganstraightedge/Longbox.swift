import Foundation
import Testing

@testable import LongboxKit

@Suite struct CleanTests {
  private let sagaTwo = "Inbox/Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz"

  @Test func plansRenamesOnADryRun() throws {
    let scanned = try ScannedLibrary()
    let renames = try scanned.library.clean(index: scanned.index, dryRun: true)
    let saga = try #require(renames.first { $0.path == sagaTwo })
    #expect(saga.newPath == "Inbox/Saga [Image] 002 (2012).cbz")
    #expect(saga.outcome == .rename)
    #expect(!renames.contains { $0.path == "Inbox/broken.cbz" })
    #expect(FileManager.default.fileExists(atPath: scanned.library.metadataRoot.appending(path: sagaTwo).path))
  }

  @Test func renamesFilesAndUpdatesTheIndex() throws {
    let scanned = try ScannedLibrary()
    try scanned.library.clean(index: scanned.index, dryRun: false)
    let renamed = "Inbox/Saga [Image] 002 (2012).cbz"
    #expect(FileManager.default.fileExists(atPath: scanned.library.metadataRoot.appending(path: renamed).path))
    #expect(try scanned.index.issue(root: "main", path: renamed) != nil)
    #expect(try scanned.index.issue(root: "main", path: sagaTwo) == nil)
  }

  @Test func leavesFilesOutsideTheInboxAlone() throws {
    let scanned = try ScannedLibrary()
    let renames = try scanned.library.clean(index: scanned.index, dryRun: true)
    #expect(renames.allSatisfy { $0.path.hasPrefix("Inbox/") })
  }

  @Test func reportsNamesThatWouldClash() throws {
    let scanned = try ScannedLibrary()
    let inbox = scanned.library.metadataRoot.appending(path: "Inbox")
    try FileManager.default.copyItem(
      at: inbox.appending(path: "Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz"),
      to: inbox.appending(path: "Saga 002 (Image) (2012).cbz"))
    let renames = try scanned.library.clean(index: scanned.index, dryRun: false)
    let clashing = renames.filter { $0.newPath == "Inbox/Saga [Image] 002 (2012).cbz" }
    #expect(clashing.count == 2)
    #expect(clashing.allSatisfy { $0.outcome == .duplicate })
    #expect(FileManager.default.fileExists(atPath: scanned.library.metadataRoot.appending(path: sagaTwo).path))
  }
}
