import Foundation
import ImageIO
import LongboxKit
import OPDS
import Testing

@testable import LongboxServer

@Suite struct OPDSServerTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"

  // MARK: - The root

  @Test func redirectsTheRootToTheAtomCatalog() async throws {
    let response = try await ServedLibrary().response("/")
    #expect(response.status == 302)
    #expect(response.location == "/opds")
  }

  @Test func navigatesInAtom() async throws {
    let served = try ServedLibrary()
    let response = try await served.response("/opds")
    let feed = try OPDS.Feed(atom: response.body)
    #expect(response.contentType == OPDS.MediaType.navigationFeed)
    #expect(feed.navigation.map(\.title) == ["Publishers", "Series", "Lists", "Recently Added", "Search"])
    #expect(feed.searchLink?.href == "/opds/opensearch.xml")
  }

  @Test func navigatesTheSameInJSON() async throws {
    let served = try ServedLibrary()
    let response = try await served.response("/opds/v2")
    let feed = try OPDS.Feed(json: response.body)
    #expect(response.contentType == "application/opds+json")
    #expect(
      feed.navigation.map(\.href) == [
        "/opds/v2/publishers", "/opds/v2/series", "/opds/v2/lists", "/opds/v2/recent", "/opds/v2/search",
      ])
    #expect(feed.searchLink?.expand(["query": "saga"]) == "/opds/v2/search?query=saga")
  }

  @Test func doesntFindAnythingElse() async throws {
    let served = try ServedLibrary()
    #expect(try await served.response("/elsewhere").status == 404)
    #expect(try await served.response("/opds", method: .post).status == 404)
  }

  // MARK: - Navigation

  @Test func listsPublishers() async throws {
    let feed = try await ServedLibrary().atom("/opds/publishers")
    #expect(
      feed.navigation.map(\.title) == [
        "(no publisher) (1)", "DC Comics (1)", "Image (2)", "Image Comics (3)", "Marvel Comics (1)",
      ])
    #expect(feed.navigation.map(\.href).contains("/opds/publishers/Image%20Comics"))
  }

  @Test func listsTheIssuesOfAPublisher() async throws {
    let served = try ServedLibrary()
    let response = try await served.response("/opds/publishers/Image")
    #expect(response.contentType == OPDS.MediaType.acquisitionFeed)
    #expect(try OPDS.Feed(atom: response.body).publications.map(\.title) == ["Big Pages #1", "Saga #2"])
    let escaped = try await served.atom("/opds/publishers/Image%20Comics")
    #expect(escaped.publications.map(\.title) == ["Saga #1: Chapter One", "Saga #1: Chapter One", "Saga #3"])
  }

  @Test func listsSeriesAndTheIssuesOfOne() async throws {
    let served = try ServedLibrary()
    let series = try await served.atom("/opds/series").navigation.first { $0.title?.hasPrefix("Saga v01") == true }
    #expect(series?.title == "Saga v01 (2012) (3)")
    #expect(series?.href == "/opds/series/issues?publisher=Image+Comics&series=Saga&volume=1")
    #expect(try await served.atom(series?.href ?? "").publications.map(\.title).last == "Saga #3")
  }

  @Test func listsListsAndTheIssuesOfOne() async throws {
    let served = try ServedLibrary()
    var list = try served.library.createReadingList(named: "Favorites")
    list.items = [try served.issue(sagaOne).reference]
    try served.library.save(&list)

    #expect(try await served.atom("/opds/lists").navigation.map(\.title) == ["Favorites (1)"])
    #expect(try await served.atom("/opds/lists/favorites").publications.map(\.title) == ["Saga #1: Chapter One"])
    #expect(try await served.response("/opds/lists/nothing").status == 404)
  }

  @Test func listsRecentlyAddedIssuesNewestFirst() async throws {
    let served = try ServedLibrary()
    try await Task.sleep(for: .milliseconds(1100))
    let inbox = served.folder.appending(path: "laptop/Inbox")
    try FileManager.default.copyItem(at: inbox.appending(path: "broken.cbz"), to: inbox.appending(path: "Newest.cbz"))
    // Recently Added goes by when a file was first seen, not when it was modified.
    try FileManager.default.setAttributes(
      [.modificationDate: Date(timeIntervalSince1970: 0)], ofItemAtPath: inbox.appending(path: "Newest.cbz").path)
    try served.library.scan(into: served.index)
    #expect(try await served.atom("/opds/recent").publications.first?.title == "Newest")
  }

  // MARK: - Search

  @Test func describesItselfWithOpenSearch() async throws {
    let response = try await ServedLibrary().response("/opds/opensearch.xml")
    #expect(response.contentType == OPDS.MediaType.openSearchDescription)
    let description = try OPDS.OpenSearchDescription(xml: response.body)
    #expect(description.atomURL?.searchHref(terms: "saga") == "/opds/search?q=saga")
  }

  @Test func searchesWithTheLibrarysQuerySyntax() async throws {
    let served = try ServedLibrary()
    #expect(try await served.atom("/opds/search?q=writer%3Avaughan+number%3A3").publications.map(\.title) == ["Saga #3"])
    #expect(try await served.json("/opds/v2/search?query=series%3Abig").publications.map(\.title) == ["Big Pages #1"])
  }

  // MARK: - The Read facet

  @Test func offersAllReadAndUnread() async throws {
    let served = try ServedLibrary()
    let group = try #require(try await served.atom("/opds/publishers/Image").facetGroups.first)
    #expect(group.title == "Read")
    #expect(group.links.map(\.title) == ["All", "Read", "Unread"])
    #expect(
      group.links.map(\.href) == [
        "/opds/publishers/Image", "/opds/publishers/Image?read=yes", "/opds/publishers/Image?read=no",
      ])
    #expect(group.links.first { $0.isActiveFacet }?.title == "All")
  }

  @Test func listsOnlyReadOrUnreadIssues() async throws {
    let served = try ServedLibrary()
    try served.library.markRead(try served.issue("Inbox/large-pages.cbz", root: "main"), read: true)
    let read = try await served.atom("/opds/publishers/Image?read=yes")
    #expect(read.publications.map(\.title) == ["Big Pages #1"])
    #expect(read.facetGroups.first?.links.first { $0.isActiveFacet }?.title == "Read")
    #expect(try await served.json("/opds/v2/recent?read=no").publications.map(\.title).contains("Big Pages #1") == false)
  }

  @Test func keepsTheFacetWhenPaging() async throws {
    let served = try ServedLibrary(pageSize: 1)
    #expect(try await served.atom("/opds/recent?read=no").nextLink?.href == "/opds/recent?read=no&page=2")
  }

  // MARK: - Paging

  @Test func pagesAcquisitionFeeds() async throws {
    let served = try ServedLibrary(pageSize: 2)
    let first = try await served.atom("/opds/publishers/Image%20Comics")
    let second = try await served.atom(first.nextLink?.href ?? "")
    #expect(first.publications.count == 2)
    #expect(first.numberOfItems == 3)
    #expect(second.publications.count == 1)
    #expect(second.nextLink == nil)
    #expect(second.previousLink?.href == "/opds/publishers/Image%20Comics")
    #expect(try await served.json("/opds/v2/recent?page=2").currentPage == 2)
  }

  // MARK: - A publication

  private func saga(in served: ServedLibrary, json: Bool = false) async throws -> OPDS.Publication {
    let feed =
      json
      ? try await served.json("/opds/v2/publishers/Image%20Comics")
      : try await served.atom("/opds/publishers/Image%20Comics")
    // The Inbox has a copy of it, with the same fingerprint, listed first; this is the one on the drive.
    let identifier = "urn:longbox:\(try served.issue(sagaOne).fingerprint)"
    return try #require(feed.publications.last { $0.identifier == identifier })
  }

  private func bigPages(in served: ServedLibrary) async throws -> OPDS.Publication {
    try #require(try await served.atom("/opds/publishers/Image").publications.first { $0.title == "Big Pages #1" })
  }

  @Test func isAddressedByItsFingerprint() async throws {
    let served = try ServedLibrary()
    let publication = try await saga(in: served)
    let fingerprint = try served.issue(sagaOne).fingerprint
    #expect(publication.identifier == "urn:longbox:\(fingerprint)")
    #expect(
      publication.acquisitionLinks.first?.href == "/opds/issues/\(fingerprint)/file/Saga%20v01%20001%20%282012%29.cbz")
  }

  @Test func servesTheFileWithoutItsNameToo() async throws {
    let served = try ServedLibrary()
    let response = try await served.response("/opds/issues/\(try served.issue(sagaOne).fingerprint)/file")
    #expect(response.status == 200)
    #expect(response.body.count == (try served.issue(sagaOne).size))
  }

  @Test func hasItsDetails() async throws {
    let publication = try await saga(in: try ServedLibrary())
    #expect(publication.authors.map(\.name) == ["Brian K. Vaughan"])
    #expect(publication.publisher == "Image Comics")
    #expect(publication.published == "2012")
  }

  @Test func linksItsFileToDownload() async throws {
    let served = try ServedLibrary()
    let link = try #require(try await saga(in: served).acquisitionLinks.first)
    #expect(link.type == "application/vnd.comicbook+zip")
    let response = try await served.response(link.href)
    #expect(response.contentType == "application/vnd.comicbook+zip")
    #expect(response.body.count == (try served.issue(sagaOne).size))
  }

  @Test func linksItsCover() async throws {
    let served = try ServedLibrary()
    let cover = try #require(try await saga(in: served).coverLink)
    #expect(try await served.response(cover.href).contentType == "image/jpeg")
  }

  @Test func streamsItsPagesWithTheLastPageRead() async throws {
    let served = try ServedLibrary()
    try served.library.recordProgress(for: try served.issue(sagaOne), page: 1, pages: 2)
    let link = try #require(try await saga(in: served).pageStreamLink)
    #expect(link.pageStream?.count == 2)
    #expect(link.pageStream?.lastRead == 1)
    let response = try await served.response(link.pageHref(pageNumber: 1))
    #expect(response.status == 200)
    #expect(response.contentType == "image/jpeg")
  }

  @Test func recordsThePageStreamedAsProgress() async throws {
    let served = try ServedLibrary()
    let link = try #require(try await saga(in: served).pageStreamLink)
    _ = try await served.response(link.pageHref(pageNumber: 0))
    let entry = try served.library.progress(for: try served.issue(sagaOne))
    #expect(entry?.page == 1)
    #expect(entry?.pages == 2)
    #expect(entry?.read == false)
  }

  @Test func marksTheIssueReadOnItsLastPage() async throws {
    let served = try ServedLibrary()
    let link = try #require(try await saga(in: served).pageStreamLink)
    _ = try await served.response(link.pageHref(pageNumber: 1))
    #expect(try served.library.progress(for: try served.issue(sagaOne))?.read == true)
  }

  @Test func doesntRecordAHeadRequest() async throws {
    let served = try ServedLibrary()
    let link = try #require(try await saga(in: served).pageStreamLink)
    let response = try await served.response(link.pageHref(pageNumber: 1), method: .head)
    #expect(response.status == 200)
    #expect(try served.library.progress(for: try served.issue(sagaOne)) == nil)
  }

  @Test func scalesStreamedPagesToAMaximumWidth() async throws {
    let served = try ServedLibrary()
    let link = try #require(try await bigPages(in: served).pageStreamLink)
    let response = try await served.response(link.pageHref(pageNumber: 0, maxWidth: 300))
    let source = try #require(CGImageSourceCreateWithData(response.body as CFData, nil))
    let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    #expect(properties[kCGImagePropertyPixelWidth] as? Int == 300)
    #expect(properties[kCGImagePropertyPixelHeight] as? Int == 450)
  }

  @Test func isListedWithoutFileOrStreamingLinksWhileItsDriveIsUnplugged() async throws {
    let served = try ServedLibrary()
    try served.unplugDrive()
    let offline = try await saga(in: served, json: true)
    #expect(offline.acquisitionLinks.isEmpty)
    #expect(offline.pageStreamLink == nil)
    let sandman = "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz"
    let file = try await served.response("/opds/issues/\(try served.issue(sandman).fingerprint)/file")
    #expect(file.status == 404)
  }

  @Test func servesAReachableCopyOfAFileWhoseDriveIsUnplugged() async throws {
    let served = try ServedLibrary()
    let saga = try served.issue(sagaOne)
    try served.unplugDrive()
    // The Inbox, on the laptop, has a copy with the same fingerprint.
    let file = try await served.response("/opds/issues/\(saga.fingerprint)/file")
    #expect(file.status == 200)
    #expect(file.body.count == saga.size)
  }

  @Test func keepsItsSavedCoverWhileItsDriveIsUnplugged() async throws {
    let served = try ServedLibrary()
    try served.unplugDrive()
    let cover = try #require(try await saga(in: served, json: true).coverLink)
    let response = try await served.response(cover.href)
    #expect(response.status == 200)
    #expect(response.contentType == "image/jpeg")
  }

  @Test func hasNoCoverWhileItsDriveIsUnpluggedIfNoneWasSaved() async throws {
    let served = try ServedLibrary()
    try FileManager.default.removeItem(at: served.index.coversFolder)
    try served.unplugDrive()
    #expect(try await saga(in: served, json: true).coverLink == nil)
  }

  @Test func isNotFoundForAFingerprintItDoesntHave() async throws {
    let response = try await ServedLibrary().response("/opds/issues/\(String(repeating: "0", count: 64))/file")
    #expect(response.status == 404)
  }

  // MARK: - HTTP Basic auth

  @Test func asksForAUserAndPassword() async throws {
    let response = try await ServedLibrary().response("/opds", user: "reader", password: "secret")
    #expect(response.status == 401)
  }

  @Test func servesWithThem() async throws {
    let authorization = "Basic " + Data("reader:secret".utf8).base64EncodedString()
    let served = try ServedLibrary()
    #expect(
      try await served.response("/opds", user: "reader", password: "secret", authorization: authorization).status == 200)
    let wrong = "Basic " + Data("reader:guess".utf8).base64EncodedString()
    #expect(try await served.response("/opds", user: "reader", password: "secret", authorization: wrong).status == 401)
  }

  // MARK: - _longbox.yml

  @Test func neverWritesTheLongboxFile() async throws {
    let served = try ServedLibrary()
    let file = served.library.metadataRoot.appending(path: "_longbox.yml")
    let before = try Data(contentsOf: file)
    for uri in ["/opds", "/opds/publishers", "/opds/series", "/opds/lists", "/opds/recent", "/opds/v2/search?query=saga"] {
      _ = try await served.response(uri)
    }
    let link = try #require(try await saga(in: served).pageStreamLink)
    _ = try await served.response(link.pageHref(pageNumber: 0))
    #expect(try Data(contentsOf: file) == before)
  }
}
