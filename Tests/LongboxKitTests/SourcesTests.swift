import ComicBookSource
import Foundation
import Synchronization
import Testing

@testable import LongboxKit

/// The library's sources as a `Sendable` value an actor can hold.
@Suite struct SourcesTests {
  private let login = Longbox.Credentials(
    sourceLogins: ["Friend": Longbox.SourceLogin(username: "reader", password: "secret")])

  private func sources(host: String = "private.example") throws -> (Longbox.Sources, ScannedLibrary) {
    let scanned = try ScannedLibrary()
    try scanned.library.addSource(.opds(name: "Friend", url: "https://\(host)/api/opds"))
    try scanned.library.addSource(.folder(name: "Shop", root: Fixtures.url("source-folder").path))
    let sources = try scanned.library.sources(credentials: login, session: CatalogURLProtocol.session)
    return (sources, scanned)
  }

  @Test func searchesFromAnotherTask() async throws {
    let (sources, _) = try sources()
    let found = try await Task.detached { try await sources.search("saga") }.value
    #expect(found.map(\.source) == ["Shop"])
  }

  @Test func fetchesACoverThroughTheSourceWithItsLogin() async throws {
    let (sources, _) = try sources()
    let listing = try await sources.browse(sourceNamed: "Friend")
    let item = try #require(listing.items.first { $0.id.contains(CatalogURLProtocol.archive) })
    let cover = try await sources.cover(of: item, from: "Friend")
    #expect(cover == (try Data(contentsOf: Fixtures.url("opds-catalog/thumbnail.png"))))
  }

  @Test func readsACoverFromAFolderSourcesFile() async throws {
    let (sources, _) = try sources()
    let item = ComicBookSource.Item(id: "Image/Saga/Saga 004 (2012).cbz", title: "Saga 004 (2012)")
    let cover = try await sources.cover(of: item, from: "Shop")
    #expect(cover?.isEmpty == false)
  }

  @Test func hasNoCoverForAnItemWithout() async throws {
    let (sources, _) = try sources()
    let item = ComicBookSource.Item(id: "https://private.example/api/archives/x/download", title: "x")
    #expect(try await sources.cover(of: item, from: "Friend") == nil)
  }

  @Test func reportsDownloadProgress() async throws {
    let (_, scanned) = try sources()
    let id = "https://private.example/api/archives/\(CatalogURLProtocol.archive)/download"
    let seen = Mutex<[Longbox.ItemDownloadProgress]>([])
    let results = try await scanned.library.download(
      itemIDs: [id], from: "Friend", index: scanned.index, credentials: login, session: CatalogURLProtocol.session
    ) { progress in
      seen.withLock { $0.append(progress) }
    }
    #expect(results.map(\.outcome) == [.imported])
    let progress = seen.withLock { $0 }
    #expect(!progress.isEmpty)
    #expect(progress.allSatisfy { $0.itemID == id })
    #expect(progress.last?.progress.bytesWritten ?? 0 > 0)
  }
}
