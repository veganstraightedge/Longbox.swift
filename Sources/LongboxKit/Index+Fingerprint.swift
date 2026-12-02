//
// Index+Fingerprint.swift
// LongboxKit
//

extension Longbox.Index {
  /// The issue whose file has `fingerprint`, or nil.
  ///
  /// Files with the same fingerprint are the same comic, so the first by root and path stands for
  /// them all.
  public func issue(fingerprint: String) throws -> Longbox.IssueDetails? {
    try issues(where: "fingerprint = ?", [fingerprint.lowercased()], orderedBy: "root, path LIMIT 1").first
  }
}
