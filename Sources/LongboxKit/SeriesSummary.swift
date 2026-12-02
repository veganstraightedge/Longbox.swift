//
// SeriesSummary.swift
// LongboxKit
//

extension Longbox {
  /// A series (one volume of it, from one publisher) and how many issues it has.
  public struct SeriesSummary: Equatable, Hashable, Sendable {
    public var publisher: String?
    public var series: String?
    public var volume: Int?
    /// The earliest year of its issues.
    public var firstYear: Int?
    public var issueCount: Int

    public init(publisher: String?, series: String?, volume: Int?, firstYear: Int?, issueCount: Int) {
      self.publisher = publisher
      self.series = series
      self.volume = volume
      self.firstYear = firstYear
      self.issueCount = issueCount
    }

    /// The series of `issues`, sorted by publisher, series and volume.
    public static func summaries(of issues: [IssueDetails]) -> [SeriesSummary] {
      var summaries: [SeriesSummary] = []
      for issue in Index.sorted(issues) {
        let last = summaries.last
        if let last, last.publisher == issue.publisher, last.series == issue.series, last.volume == issue.volume {
          summaries[summaries.count - 1].issueCount += 1
          let years = [last.firstYear, issue.year].compactMap { $0 }
          summaries[summaries.count - 1].firstYear = years.min()
        } else {
          summaries.append(
            SeriesSummary(
              publisher: issue.publisher, series: issue.series, volume: issue.volume, firstYear: issue.year,
              issueCount: 1))
        }
      }
      return summaries
    }
  }
}
