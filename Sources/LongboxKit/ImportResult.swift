//
// ImportResult.swift
// LongboxKit
//

import Foundation

extension Longbox {
  /// One file given to import, and what became of it.
  public struct ImportResult: Equatable, Sendable {
    /// The file given.
    public var source: URL
    /// Its path in the inbox root, when it was imported or would have been.
    public var path: String?
    public var outcome: ImportOutcome

    public init(source: URL, path: String?, outcome: ImportOutcome) {
      self.source = source
      self.path = path
      self.outcome = outcome
    }
  }
}
