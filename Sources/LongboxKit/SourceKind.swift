//
// SourceKind.swift
// LongboxKit
//

extension Longbox {
  /// The kinds of comic book source a library can register.
  public enum SourceKind: String, CaseIterable, Equatable, Hashable, Sendable {
    /// A folder of comic book files, such as one on a mounted drive or a file server.
    case folder
    /// An OPDS catalog, such as Komga, Kavita or another Longbox.
    case opds
  }
}
