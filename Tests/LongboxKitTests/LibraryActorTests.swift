import Foundation
import Testing

@testable import LongboxKit

@Suite struct LibraryActorTests {
  @Test func scansFromAnActor() async throws {
    let store = LibraryActor(
      library: try Longbox.Library(at: Fixtures.copy("library")),
      index: try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3")))
    let report = try await store.scan()
    #expect(report.added == 7)
    #expect(try await store.issueCount() == 7)
  }

  @Test func downloadsFromAnActor() async throws {
    let library = try Longbox.Library(at: Fixtures.copy("library"))
    try library.addSource(.opds(name: "Friend", url: "https://public.example/api/opds"))
    let store = LibraryActor(
      library: library, index: try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3")))
    let id = "https://public.example/api/archives/\(CatalogURLProtocol.archive)/download"
    let results = try await store.download(
      [id], from: "Friend", credentials: Longbox.Credentials(), session: CatalogURLProtocol.session)
    #expect(results.map(\.outcome) == [.imported])
    #expect(try await store.browse("Friend", credentials: Longbox.Credentials(), session: CatalogURLProtocol.session) > 0)
  }
}
