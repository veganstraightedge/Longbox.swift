//
// FileRename.swift
// LongboxKit
//

extension Longbox {
  /// A file whose cleaned name differs from its name.
  public struct FileRename: Equatable, Sendable {
    /// The content root id.
    public var root: String
    /// The file's path now.
    public var path: String
    /// The path with the cleaned name.
    public var newPath: String
    public var outcome: RenameOutcome

    public init(root: String, path: String, newPath: String, outcome: RenameOutcome) {
      self.root = root
      self.path = path
      self.newPath = newPath
      self.outcome = outcome
    }
  }
}
