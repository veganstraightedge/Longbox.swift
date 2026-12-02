import Foundation
import Testing

@testable import LongboxKit

@Suite struct MetadataIdentifiersTests {
  @Test func readsAMetronSlug() {
    let identifiers = Longbox.MetadataIdentifiers(webLinks: ["https://metron.cloud/issue/saga-2012-1/"])
    #expect(identifiers.metron == "saga-2012-1")
  }

  @Test func readsAComicVineID() {
    let identifiers = Longbox.MetadataIdentifiers(webLinks: [
      "https://comicvine.gamespot.com/saga-1/4000-325014/"
    ])
    #expect(identifiers.comicVine == "325014")
  }

  @Test func readsAGrandComicsDatabaseID() {
    let identifiers = Longbox.MetadataIdentifiers(webLinks: ["https://www.comics.org/issue/1003/"])
    #expect(identifiers.grandComicsDatabase == "1003")
  }

  @Test func readsSeveral() {
    let identifiers = Longbox.MetadataIdentifiers(webLinks: [
      "https://metron.cloud/issue/saga-2012-1/", "https://comicvine.gamespot.com/saga-1/4000-325014/",
    ])
    #expect(identifiers.metron == "saga-2012-1")
    #expect(identifiers.comicVine == "325014")
    #expect(identifiers.grandComicsDatabase == nil)
  }

  @Test func ignoresOtherLinks() {
    let identifiers = Longbox.MetadataIdentifiers(webLinks: [
      "https://example.com/issue/1/", "https://metron.cloud/series/saga-2012/",
      "https://comicvine.gamespot.com/saga/4050-45736/",
    ])
    #expect(identifiers.isEmpty)
  }
}
