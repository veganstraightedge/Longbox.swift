//
// SourceRegistration.swift
// LongboxKit
//

import ComicBookSource
import Foundation
import Yams

extension Longbox {
  /// A comic book source the library uses, kept in `_longbox/sources.yml` (no secrets).
  public struct SourceRegistration: Equatable, Hashable, Sendable {
    public var name: String
    public var kind: SourceKind
    /// For a folder source: the folder, absolute or relative to the metadata root.
    public var root: String

    public init(name: String, kind: SourceKind, root: String) {
      self.name = name
      self.kind = kind
      self.root = root
    }

    init?(node: Node) {
      let mapping = node.mapping
      guard let name = YAMLNodes.text(mapping?["name"]),
        let kind = YAMLNodes.text(mapping?["kind"]).flatMap(SourceKind.init(rawValue:)),
        let root = YAMLNodes.text(mapping?["root"])
      else { return nil }
      self.init(name: name, kind: kind, root: root)
    }

    var node: Node {
      YAMLNodes.mapping([
        ("name", YAMLNodes.string(name)), ("kind", YAMLNodes.string(kind.rawValue)), ("root", YAMLNodes.string(root)),
      ])
    }
  }
}
