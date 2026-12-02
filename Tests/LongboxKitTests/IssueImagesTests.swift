import Foundation
import ImageIO
import Testing

@testable import LongboxKit

@Suite struct IssueImagesTests {
  /// The fixture library with `comics/large-pages.cbz` in its Inbox, scanned.
  private func library() throws -> ScannedLibrary {
    var scanned = try ScannedLibrary()
    try FileManager.default.copyItem(
      at: Fixtures.url("comics/large-pages.cbz"),
      to: scanned.library.metadataRoot.appending(path: "Inbox/large-pages.cbz"))
    try scanned.library.scan(into: scanned.index)
    scanned.library = try Longbox.Library(at: scanned.library.metadataRoot)
    return scanned
  }

  private func size(of data: Data) throws -> (width: Int, height: Int, type: String?) {
    let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
    let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    return (
      properties[kCGImagePropertyPixelWidth] as? Int ?? 0, properties[kCGImagePropertyPixelHeight] as? Int ?? 0,
      CGImageSourceGetType(source) as String?
    )
  }

  private func images(_ path: String, in scanned: ScannedLibrary) throws -> Longbox.IssueImages {
    Longbox.IssueImages(library: scanned.library, issue: try scanned.issue(path), index: scanned.index)
  }

  @Test func countsPages() throws {
    let scanned = try library()
    #expect(try images("Inbox/large-pages.cbz", in: scanned).pageCount() == 2)
  }

  @Test func sendsAJPEGPageAsItIs() throws {
    let scanned = try library()
    let page = try images("Inbox/large-pages.cbz", in: scanned).page(1)
    #expect(page.contentType == "image/jpeg")
    #expect(try size(of: page.data).width == 600)
  }

  @Test func turnsAnotherPageIntoAJPEG() throws {
    let scanned = try library()
    let page = try images("Inbox/large-pages.cbz", in: scanned).page(0)
    #expect(try size(of: page.data).type == "public.jpeg")
  }

  @Test func scalesAPageToAMaximumWidth() throws {
    let scanned = try library()
    let page = try images("Inbox/large-pages.cbz", in: scanned).page(0, maxWidth: 300)
    let found = try size(of: page.data)
    #expect(found.width == 300)
    #expect(found.height == 450)
  }

  @Test func doesntScaleAPageUp() throws {
    let scanned = try library()
    let page = try images("Inbox/large-pages.cbz", in: scanned).page(1, maxWidth: 1200)
    #expect(try size(of: page.data).width == 600)
  }

  @Test func refusesAPageItDoesntHave() throws {
    let scanned = try library()
    #expect(throws: LongboxError.noSuchPage(2)) { try images("Inbox/large-pages.cbz", in: scanned).page(2) }
  }

  @Test func readsTheSavedCover() throws {
    let scanned = try library()
    let cover = try #require(try images("Inbox/large-pages.cbz", in: scanned).cover())
    #expect(cover.contentType == "image/jpeg")
    #expect(try size(of: cover.data).height == 600)
  }

  @Test func hasNoCoverForAnUnreadableComic() throws {
    let scanned = try library()
    #expect(try images("Inbox/broken.cbz", in: scanned).cover() == nil)
  }

  @Test func findsAnIssueByFingerprint() throws {
    let scanned = try library()
    let saga = try scanned.issue("Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz")
    // The copy in the Inbox has the same fingerprint; the first by root and path stands for both.
    #expect(try scanned.index.issue(fingerprint: saga.fingerprint)?.path == "Inbox/Saga v01 001 (2012) copy.cbz")
    #expect(try scanned.index.issue(fingerprint: "0") == nil)
  }

  @Test func prefersAReachableFileWithTheFingerprint() throws {
    var scanned = try library()
    let saga = try scanned.issue("Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz")
    var offline = saga
    offline.root = "archive"
    offline.path = "Inbox/A First Copy.cbz"
    try scanned.index.save(offline)
    scanned.library.configuration.contentRoots.append(
      Longbox.ContentRoot(id: "archive", path: "/Volumes/LongboxSpecNeverMounted/Longbox"))

    #expect(try scanned.index.issue(fingerprint: saga.fingerprint)?.root == "archive")
    let found = try scanned.library.issue(fingerprint: saga.fingerprint, index: scanned.index)
    #expect(found?.root == "main")
    #expect(found?.path == "Inbox/Saga v01 001 (2012) copy.cbz")
  }
}
