import Foundation
import ImageIO
import Testing

@testable import LongboxKit

@Suite struct CoverTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"

  @Test func makesCoverThumbnailsWhileScanning() throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    let cover = scanned.index.coverURL(fingerprint: saga.fingerprint)
    #expect(cover.deletingLastPathComponent().lastPathComponent == "covers")
    let source = try #require(CGImageSourceCreateWithURL(cover as CFURL, nil))
    #expect(CGImageSourceGetType(source) as String? == "public.jpeg")
  }

  @Test func makesNoneForAnUnreadableComic() throws {
    let scanned = try ScannedLibrary()
    let broken = try scanned.issue("Inbox/broken.cbz")
    #expect(!FileManager.default.fileExists(atPath: scanned.index.coverURL(fingerprint: broken.fingerprint).path))
  }

  @Test func makesNoneWhenAsked() throws {
    let library = try Longbox.Library(at: Fixtures.copy("library"))
    let index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    let report = try library.scan(into: index, covers: false)
    #expect(report.covers == 0)
    #expect(!FileManager.default.fileExists(atPath: index.coversFolder.path))
  }

  @Test func makesMissingCoversOnALaterScan() throws {
    let library = try Longbox.Library(at: Fixtures.copy("library"))
    let index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    try library.scan(into: index, covers: false)
    let report = try library.scan(into: index)
    #expect(report.unchanged == 7)
    #expect(report.covers > 0)
    #expect(try library.scan(into: index).covers == 0)
  }
}
