//
// Index+Fingerprint.swift
// LongboxKit
//

extension Longbox.Index {
  /// The first issue by root and path whose file has `fingerprint`, or nil.
  ///
  /// Files with the same fingerprint are the same comic. ``Longbox/Library/issue(fingerprint:index:)``
  /// prefers one whose file can be reached.
  public func issue(fingerprint: String) throws -> Longbox.IssueDetails? {
    try issues(fingerprint: fingerprint).first
  }

  /// Every issue whose file has `fingerprint`, by root and path.
  public func issues(fingerprint: String) throws -> [Longbox.IssueDetails] {
    try issues(where: "fingerprint = ?", [fingerprint.lowercased()], orderedBy: "root, path")
  }
}
