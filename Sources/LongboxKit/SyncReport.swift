//
// SyncReport.swift
// LongboxKit
//

extension Longbox {
  /// What a sync copied.
  public struct SyncReport: Equatable, Sendable {
    /// Files new or changed at the destination.
    public var copied = 0
    /// Files already the same at the destination.
    public var unchanged = 0
    /// Content roots that weren't reachable, and weren't copied.
    public var unreachableRoots: [String] = []

    public init() {}
  }
}
