//
// PendingKind.swift
// LongboxKit
//

extension Longbox {
  /// What a pending change does.
  public enum PendingKind: String, Equatable, Hashable, Sendable {
    /// Writes changes into the issue's `ComicInfo.xml`.
    case edit
    /// Moves the issue's file.
    case move
  }
}
