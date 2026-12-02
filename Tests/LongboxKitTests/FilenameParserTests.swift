import Testing

@testable import LongboxKit

@Suite struct FilenameParserTests {
  @Test func readsACanonicalName() {
    let parsed = Longbox.FilenameParser.parse("Sandman, The v02 001 (1989)")
    #expect(parsed.series == "Sandman, The")
    #expect(parsed.volume == 2)
    #expect(parsed.number == "1")
    #expect(parsed.year == 1989)
    #expect(parsed.publisher == nil)
  }

  @Test func readsAHashNumber() {
    let parsed = Longbox.FilenameParser.parse("Saga #54 (2018)")
    #expect(parsed.series == "Saga")
    #expect(parsed.number == "54")
    #expect(parsed.volume == nil)
  }

  @Test func readsAnUncleanedName() {
    let parsed = Longbox.FilenameParser.parse("Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire)")
    #expect(parsed.series == "Saga")
    #expect(parsed.number == "2")
    #expect(parsed.year == 2012)
  }

  @Test func readsAPublisherInBrackets() {
    let parsed = Longbox.FilenameParser.parse("Saga v01 001 (2012) [Image]")
    #expect(parsed.publisher == "Image")
    #expect(parsed.series == "Saga")
  }

  @Test func readsAtTags() {
    let parsed = Longbox.FilenameParser.parse("Saga v01 001 (2012) @Adult @Favorite")
    #expect(parsed.tags == ["Adult", "Favorite"])
    #expect(parsed.series == "Saga")
  }

  @Test func readsANameWithOnlyASeries() {
    let parsed = Longbox.FilenameParser.parse("Love and Rockets")
    #expect(parsed.series == "Love and Rockets")
    #expect(parsed.number == nil)
    #expect(parsed.year == nil)
  }

  @Test func keepsASeriesSubtitle() {
    let parsed = Longbox.FilenameParser.parse("Batman - Year One 001 (1987)")
    #expect(parsed.series == "Batman - Year One")
  }

  @Test func readsAnEmptyName() {
    #expect(Longbox.FilenameParser.parse("").series == nil)
  }
}
