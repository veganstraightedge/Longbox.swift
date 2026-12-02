import ComicBookSource
import Foundation
import Testing

@testable import LongboxKit

@Suite struct ComicSourcesTests {
  private func libraryWithSource() throws -> ScannedLibrary {
    let scanned = try ScannedLibrary()
    try scanned.library.addSource(
      Longbox.SourceRegistration(name: "Shop", kind: .folder, root: Fixtures.url("source-folder").path))
    return scanned
  }

  @Test func hasNoSourcesAtFirst() throws {
    #expect(try ScannedLibrary().library.sourceRegistrations().isEmpty)
  }

  @Test func registersASource() throws {
    let scanned = try libraryWithSource()
    let registrations = try scanned.library.sourceRegistrations()
    #expect(registrations.map(\.name) == ["Shop"])
    #expect(registrations[0].kind == .folder)
    let yaml = try String(contentsOf: scanned.library.stateFolder.appending(path: "sources.yml"), encoding: .utf8)
    #expect(yaml.hasPrefix("---\nsources:\n- name: Shop\n  kind: folder\n  root: "))
  }

  @Test func refusesTheSameNameTwice() throws {
    let scanned = try libraryWithSource()
    #expect(throws: LongboxError.sourceExists("shop")) {
      try scanned.library.addSource(Longbox.SourceRegistration(name: "shop", kind: .folder, root: "/tmp"))
    }
  }

  @Test func searchesASource() async throws {
    let scanned = try libraryWithSource()
    let source = try scanned.library.source(named: "shop")
    let found = try await source.search(for: "saga")
    #expect(found.items.map(\.id) == ["Image/Saga/Saga 004 (2012).cbz"])
  }

  @Test func downloadsIntoTheInbox() async throws {
    let scanned = try libraryWithSource()
    let results = try await scanned.library.download(
      itemIDs: ["Image/Saga/Saga 004 (2012).cbz"], from: "Shop", index: scanned.index)
    #expect(results.map(\.outcome) == [.imported])
    #expect(results[0].path == "Inbox/Saga 004 (2012).cbz")
    #expect(try scanned.index.issue(root: "main", path: "Inbox/Saga 004 (2012).cbz")?.number == "4")
    #expect(FileManager.default.fileExists(atPath: Fixtures.url("source-folder/Image/Saga/Saga 004 (2012).cbz").path))
  }

  @Test func refusesAnUnknownSource() throws {
    let scanned = try libraryWithSource()
    #expect(throws: LongboxError.noSuchSource("Library")) { try scanned.library.source(named: "Library") }
  }
}
