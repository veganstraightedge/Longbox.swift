//
// PendingProblem.swift
// LongboxKit
//

extension Longbox {
  /// Why a pending change wasn't applied, and is kept.
  public enum PendingProblem: Equatable, Hashable, Sendable {
    /// Its issue can't be found.
    case missing
    /// The file changed since the change was queued, so it isn't overwritten.
    case changedSinceQueued
    /// Another file is already at the move's destination.
    case destinationExists
    /// Applying it failed.
    case failed(String)
  }
}
