//
// Index+Resolve.swift
// LongboxKit
//

extension Longbox.Index {
  /// The issue `reference` points at, or nil when it's missing.
  ///
  /// The best match wins: an issue with one of the same metadata ids, then one with the same
  /// fingerprint and size, then one at the same root and path. Among several matches, the one at the
  /// same root and path is preferred.
  public func resolve(_ reference: Longbox.IssueReference) throws -> Longbox.IssueDetails? {
    let identifiers = reference.identifiers
    let idColumns: [(String, String?)] = [
      ("metron", identifiers.metron), ("comic_vine", identifiers.comicVine),
      ("gcd", identifiers.grandComicsDatabase),
    ]
    for (column, value) in idColumns {
      guard let value else { continue }
      let matches = try issues(where: "\(column) = ?", [value])
      if let best = Self.best(of: matches, for: reference) { return best }
    }

    if let fingerprint = reference.fingerprint, let size = reference.size {
      let matches = try issues(where: "fingerprint = ? AND size = ?", [fingerprint, size])
      if let best = Self.best(of: matches, for: reference) { return best }
    }

    guard let root = reference.root, let path = reference.path else { return nil }
    return try issue(root: root, path: path)
  }

  private static func best(
    of matches: [Longbox.IssueDetails], for reference: Longbox.IssueReference
  ) -> Longbox.IssueDetails? {
    matches.first { $0.root == reference.root && $0.path == reference.path }
      ?? matches.first { $0.fingerprint == reference.fingerprint }
      ?? matches.first
  }
}
