//
// ImportOutcome.swift
// LongboxKit
//

extension Longbox {
  /// What importing did with one file.
  public enum ImportOutcome: Equatable, Hashable, Sendable {
    /// It's in `Inbox/` now.
    case imported
    /// A file with its name is already in `Inbox/`, so it was skipped.
    case destinationExists
    /// It isn't a comic file, so it was skipped.
    case notAComic
    /// Copying or converting it failed.
    case failed(String)
  }
}
