//
// OrganizerOutcome.swift
// LongboxKit
//

extension Longbox {
  /// What organizing does, or would do, with one issue.
  public enum OrganizerOutcome: Equatable, Hashable, Sendable {
    /// The file moves to its place.
    case move
    /// The destination's content root is unreachable, so the move is queued as a pending change.
    case queue
    /// Another file is already where it would go, so it's skipped.
    case destinationExists
    /// Its own content root is unreachable, so it's skipped.
    case sourceUnreachable
  }
}
