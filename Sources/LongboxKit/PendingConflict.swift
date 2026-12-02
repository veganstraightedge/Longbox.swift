//
// PendingConflict.swift
// LongboxKit
//

extension Longbox {
  /// A pending change that couldn't be applied, and why.
  public struct PendingConflict: Equatable, Sendable {
    public var change: PendingChange
    public var problem: PendingProblem

    public init(change: PendingChange, problem: PendingProblem) {
      self.change = change
      self.problem = problem
    }
  }
}
