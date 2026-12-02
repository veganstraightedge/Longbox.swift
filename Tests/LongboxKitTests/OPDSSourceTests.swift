import ComicBookSource
import Foundation
import Testing

@testable import LongboxKit

@Suite struct OPDSSourceTests {
  private func library(host: String = "public.example") throws -> ScannedLibrary {
    let scanned = try ScannedLibrary()
    try scanned.library.addSource(.opds(name: "Friend", url: "https://\(host)/api/opds"))
    return scanned
  }

  private func credentials() -> Longbox.Credentials {
    Longbox.Credentials(sourceLogins: ["Friend": Longbox.SourceLogin(username: "reader", password: "secret")])
  }

  @Test func registersAnOPDSCatalog() throws {
    let scanned = try library()
    let registration = try #require(try scanned.library.sourceRegistrations().first)
    #expect(registration.kind == .opds)
    #expect(registration.location == "https://public.example/api/opds")
    let yaml = try String(contentsOf: scanned.library.stateFolder.appending(path: "sources.yml"), encoding: .utf8)
    #expect(yaml.contains("- name: Friend\n  kind: opds\n  url: https://public.example/api/opds\n"))
  }

  @Test func refusesAURLThatIsntHTTP() throws {
    let scanned = try ScannedLibrary()
    #expect(throws: LongboxError.invalidSourceURL("ftp://example.com/opds")) {
      try scanned.library.addSource(.opds(name: "Old", url: "ftp://example.com/opds"))
    }
  }

  @Test func browsesACatalog() async throws {
    let scanned = try library()
    let listing = try await scanned.library.browse(
      sourceNamed: "friend", credentials: Longbox.Credentials(), session: CatalogURLProtocol.session)
    #expect(listing.items.first?.title == "Fate GO MEMO 3")
  }

  @Test func signsInWithTheCatalogsLogin() async throws {
    let scanned = try library(host: "private.example")
    let listing = try await scanned.library.browse(
      sourceNamed: "Friend", credentials: credentials(), session: CatalogURLProtocol.session)
    #expect(!listing.items.isEmpty)
    await #expect(throws: (any Error).self) {
      try await scanned.library.browse(
        sourceNamed: "Friend", credentials: Longbox.Credentials(), session: CatalogURLProtocol.session)
    }
  }

  @Test func downloadsFromACatalogIntoTheInbox() async throws {
    let scanned = try library(host: "private.example")
    let id = "https://private.example/api/archives/\(CatalogURLProtocol.archive)/download"
    let results = try await scanned.library.download(
      itemIDs: [id], from: "Friend", index: scanned.index, credentials: credentials(),
      session: CatalogURLProtocol.session)
    #expect(results.map(\.outcome) == [.imported])
    #expect(results[0].path == "Inbox/download.cbz")
  }

  @Test func searchesEverySource() async throws {
    let scanned = try library()
    try scanned.library.addSource(.folder(name: "Shop", root: Fixtures.url("source-folder").path))
    let found = try await scanned.library.search(
      sources: "saga", credentials: Longbox.Credentials(), session: CatalogURLProtocol.session)
    #expect(found.map(\.source) == ["Shop"])
    #expect(found.map(\.item.id) == ["Image/Saga/Saga 004 (2012).cbz"])
  }

  @Test func removesASource() throws {
    let scanned = try library()
    try scanned.library.removeSource(named: "FRIEND")
    #expect(try scanned.library.sourceRegistrations().isEmpty)
    #expect(throws: LongboxError.noSuchSource("Friend")) { try scanned.library.removeSource(named: "Friend") }
  }
}
