//
// ScanReport.swift
// LongboxKit
//

extension Longbox {
  /// What a scan changed in the index.
  public struct ScanReport: Equatable, Sendable {
    /// Comic files new to the index.
    public var added = 0
    /// Comic files whose size or modification time changed.
    public var updated = 0
    /// Comic files no longer in a reachable content root.
    public var removed = 0
    /// Comic files that hadn't changed.
    public var unchanged = 0
    /// Cover thumbnails made.
    public var covers = 0
    /// Cover thumbnails removed, their files being gone from the library.
    public var coversRemoved = 0
    /// The ids of content roots that weren't reachable, whose rows were left as they were.
    public var unreachableRoots: [String] = []

    public init() {}
  }
}
