//
// Library+Fingerprint.swift
// LongboxKit
//

extension Longbox.Library {
  /// The issue whose file has `fingerprint`: of several (the same comic in more than one place), the
  /// first by root and path whose file can be reached, or else the first; nil when there's none.
  public func issue(fingerprint: String, index: Longbox.Index) throws -> Longbox.IssueDetails? {
    let issues = try index.issues(fingerprint: fingerprint)
    return issues.first { Longbox.IssueImages(library: self, issue: $0, index: index).isReachable } ?? issues.first
  }
}
