//
// OrganizerMove.swift
// LongboxKit
//

extension Longbox {
  /// An issue that isn't where organizing puts it, where it goes, and what happens.
  public struct OrganizerMove: Equatable, Sendable {
    public var issue: IssueDetails
    /// The content root and path it goes to.
    public var destination: IssueReference
    public var outcome: OrganizerOutcome

    public init(issue: IssueDetails, destination: IssueReference, outcome: OrganizerOutcome) {
      self.issue = issue
      self.destination = destination
      self.outcome = outcome
    }
  }
}
