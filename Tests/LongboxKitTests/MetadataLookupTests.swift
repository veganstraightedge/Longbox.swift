import ComicBook
import ComicInfo
import ComicInfoLocal
import Foundation
import Testing

@testable import LongboxKit

@Suite struct MetadataLookupTests {
  private let sagaOne = "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"

  private func lookup() -> Longbox.MetadataLookup {
    Longbox.MetadataLookup(local: Local(root: Fixtures.url("metadata-cache")), online: [])
  }

  @Test func asksAboutAnIssueBySeriesNumberAndYear() throws {
    let scanned = try ScannedLibrary()
    let query = Longbox.MetadataLookup.query(for: try scanned.issue(sagaOne))
    #expect(query.series == "Saga")
    #expect(query.number == "1")
    #expect(query.year == 2012)
  }

  @Test func findsKeptMatches() async throws {
    let matches = try await lookup().matches(for: ComicInfo.Issue(number: "1", series: "Saga", year: 2012))
    #expect(matches.map(\.id).contains("metron-31660"))
  }

  @Test func readsAKeptMatch() async throws {
    let query = ComicInfo.Issue(number: "1", series: "Saga", year: 2012)
    let found = try await lookup().issue(matchID: "metron-31660", for: query)
    #expect(found.series == "Saga")
    #expect(found.publisher == "Image")
  }

  @Test func refusesAMatchItDoesntHave() async throws {
    let query = ComicInfo.Issue(number: "1", series: "Saga", year: 2012)
    await #expect(throws: LongboxError.noSuchMatch("metron-1")) {
      try await lookup().issue(matchID: "metron-1", for: query)
    }
  }

  @Test func fillsOnlyBlanks() throws {
    let current = ComicInfo.Issue(number: "1", series: "Saga", title: "Chapter One", year: 2012)
    let found = ComicInfo.Issue(
      colorist: "Fiona Staples", number: "1", publisher: "Image", series: "Saga", title: "The Will", volume: 1,
      year: 2012)
    let changes = try Longbox.MetadataLookup.changes(fillingBlanksOf: current, with: found)
    #expect(changes == ["Colorist": "Fiona Staples", "Publisher": "Image", "Volume": "1"])
  }

  @Test func appliesAMatchAsAPendingEdit() async throws {
    let scanned = try ScannedLibrary()
    let saga = try scanned.issue(sagaOne)
    let changes = try await scanned.library.applyMetadata(
      matchID: "metron-31660", to: saga, lookup: lookup(), index: scanned.index)
    #expect(changes["Title"] == nil)
    #expect(!changes.isEmpty)
    let pending = try scanned.library.pendingChanges()
    #expect(pending.count == 1)
    #expect(pending[0].changes == changes)
  }
}
