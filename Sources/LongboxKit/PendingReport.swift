//
// PendingReport.swift
// LongboxKit
//

extension Longbox {
  /// What applying the pending changes did.
  public struct PendingReport: Equatable, Sendable {
    /// The changes applied, and removed from the queue.
    public var applied: [PendingChange] = []
    /// The changes kept because of a conflict.
    public var conflicts: [PendingConflict] = []
    /// The changes kept because a content root they need is unreachable.
    public var waiting: [PendingChange] = []

    public init() {}
  }
}
