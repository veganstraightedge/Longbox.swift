//
// RenameOutcome.swift
// LongboxKit
//

extension Longbox {
  /// What cleaning does, or would do, with one file name.
  public enum RenameOutcome: Equatable, Hashable, Sendable {
    /// The file is renamed.
    case rename
    /// Another file would get the same name, so neither is renamed.
    case duplicate
    /// A file already has the new name, so it isn't renamed.
    case destinationExists
  }
}
