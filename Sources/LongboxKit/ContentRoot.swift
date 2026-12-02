//
// ContentRoot.swift
// LongboxKit
//

extension Longbox {
  /// A folder holding a library's comic files, listed under `content_roots` in `_longbox.yml`.
  public struct ContentRoot: Equatable, Hashable, Sendable {
    /// The name references and the index use for this root, such as `main` or `archive`.
    public var id: String

    /// The folder: absolute, or relative to the library's metadata root.
    public var path: String

    public init(id: String, path: String) {
      self.id = id
      self.path = path
    }
  }
}
