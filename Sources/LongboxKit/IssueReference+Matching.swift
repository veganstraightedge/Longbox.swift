//
// IssueReference+Matching.swift
// LongboxKit
//

extension Longbox.IssueReference {
  /// Whether this reference points at `issue`: by a metadata id, by fingerprint and size, or by root
  /// and path.
  public func matches(_ issue: Longbox.IssueDetails) -> Bool {
    let mine = identifiers
    let theirs = issue.identifiers
    if let metron = mine.metron, metron == theirs.metron { return true }
    if let comicVine = mine.comicVine, comicVine == theirs.comicVine { return true }
    if let gcd = mine.grandComicsDatabase, gcd == theirs.grandComicsDatabase { return true }
    if let fingerprint, fingerprint == issue.fingerprint, size == issue.size { return true }
    return root == issue.root && path == issue.path
  }
}
