import Foundation
import Testing

@testable import LongboxKit

@Suite struct SummaryTests {
  @Test func summarizesPublishers() throws {
    let library = try ScannedLibrary()
    let issues = try library.index.search(Longbox.SearchQuery(""))
    let summaries = Longbox.PublisherSummary.summaries(of: issues)
    #expect(summaries.map(\.name) == [nil, "DC Comics", "Image", "Image Comics", "Marvel Comics"])
    #expect(summaries.map(\.issueCount) == [1, 1, 1, 3, 1])
  }

  @Test func summarizesSeries() throws {
    let library = try ScannedLibrary()
    let issues = try library.index.search(Longbox.SearchQuery("saga"))
    let summaries = Longbox.SeriesSummary.summaries(of: issues)
    #expect(summaries.count == 2)
    #expect(
      summaries[0] == Longbox.SeriesSummary(publisher: "Image", series: "Saga", volume: nil, firstYear: 2012, issueCount: 1))
    #expect(
      summaries[1]
        == Longbox.SeriesSummary(publisher: "Image Comics", series: "Saga", volume: 1, firstYear: 2012, issueCount: 3))
  }
}
