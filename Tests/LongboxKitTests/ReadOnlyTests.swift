import Foundation
import Testing

@testable import LongboxKit

/// Opening, scanning, searching and reading a library never write its `_longbox.yml`.
@Suite struct ReadOnlyTests {
  private func bytes(of library: URL) throws -> Data {
    try Data(contentsOf: library.appending(path: "_longbox.yml"))
  }

  @Test func leavesTheLongboxFileAlone() async throws {
    let folder = try Fixtures.copy("library")
    let before = try bytes(of: folder)

    let library = try Longbox.Library(at: folder)
    let index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    try library.scan(into: index)
    _ = try library.search(Longbox.SearchQuery("saga read:no"), in: index)
    _ = try library.doctor(index: index)
    _ = try library.readingLists()
    _ = try library.favorites()
    _ = try library.pendingChanges()
    _ = try library.organize(index: index, dryRun: true)
    _ = try library.clean(index: index, dryRun: true)

    #expect(try bytes(of: folder) == before)
  }

  @Test func leavesAScriptsEraFileAlone() throws {
    let folder = try Fixtures.copy("configs/legacy")
    let before = try bytes(of: folder)
    let library = try Longbox.Library(at: folder)
    let index = try Longbox.Index(at: Fixtures.temporaryFolder().appending(path: "index.sqlite3"))
    try library.scan(into: index, covers: false)
    #expect(library.configuration.publishersRoot == "archive")
    #expect(try bytes(of: folder) == before)
  }

  @Test func derivesAnIDFromThePathWhenThereIsNone() throws {
    let folder = try Fixtures.copy("configs/legacy")
    let first = try Longbox.Library(at: folder)
    let second = try Longbox.Library(at: folder)
    #expect(first.id == second.id)
    #expect(first.id == Longbox.Library.derivedID(for: folder))
    #expect(first.id.wholeMatch(of: /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/) != nil)
    #expect(first.configuration.id == nil)
  }

  @Test func derivesTheIDFromTheSHA256OfThePath() {
    // printf %s /Users/reader/Movies/Longbox | shasum -a 256
    let id = Longbox.Library.derivedID(for: URL(filePath: "/Users/reader/Movies/Longbox"))
    #expect(id == "2d01073c-90be-249e-3bb7-60d6397c2158")
  }

  @Test func writesTheDerivedIDOnTheFirstWrite() throws {
    let folder = try Fixtures.copy("configs/legacy")
    var library = try Longbox.Library(at: folder)
    let id = library.id
    library.configuration.add(["Image"], to: .publishers)
    try library.save()
    #expect(try Longbox.Library(at: folder).configuration.id == id)
  }
}
