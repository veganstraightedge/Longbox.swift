//
// PublisherSummary.swift
// LongboxKit
//

extension Longbox {
  /// A publisher and how many issues it has.
  public struct PublisherSummary: Equatable, Hashable, Sendable {
    /// The publisher, or nil for issues with none.
    public var name: String?
    public var issueCount: Int

    public init(name: String?, issueCount: Int) {
      self.name = name
      self.issueCount = issueCount
    }

    /// The publishers of `issues`, in the order the issues are in.
    public static func summaries(of issues: [IssueDetails]) -> [PublisherSummary] {
      var summaries: [PublisherSummary] = []
      for issue in Index.sorted(issues) {
        if summaries.last?.name == issue.publisher, !summaries.isEmpty {
          summaries[summaries.count - 1].issueCount += 1
        } else {
          summaries.append(PublisherSummary(name: issue.publisher, issueCount: 1))
        }
      }
      return summaries
    }
  }
}
