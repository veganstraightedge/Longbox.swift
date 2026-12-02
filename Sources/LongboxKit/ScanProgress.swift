//
// ScanProgress.swift
// LongboxKit
//

extension Longbox {
  /// How far a scan has got.
  public struct ScanProgress: Equatable, Sendable {
    /// Comic files looked at so far.
    public var scanned: Int
    /// Comic files in every reachable content root.
    public var total: Int
    /// The content root being scanned.
    public var root: String?

    public init(scanned: Int, total: Int, root: String?) {
      self.scanned = scanned
      self.total = total
      self.root = root
    }
  }
}
