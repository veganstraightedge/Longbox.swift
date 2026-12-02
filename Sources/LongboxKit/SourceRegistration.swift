//
// SourceRegistration.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox {
  /// A comic book source the library uses, kept in `_longbox/sources.yml` (no secrets):
  /// `{name, kind: folder, root}` or `{name, kind: opds, url}`.
  public struct SourceRegistration: Equatable, Hashable, Sendable {
    public var name: String
    public var kind: SourceKind
    /// A folder source's folder (absolute, or relative to the metadata root), or an OPDS source's catalog URL.
    public var location: String

    public init(name: String, kind: SourceKind, location: String) {
      self.name = name
      self.kind = kind
      self.location = location
    }

    /// A folder of comic files.
    public static func folder(name: String, root: String) -> SourceRegistration {
      SourceRegistration(name: name, kind: .folder, location: root)
    }

    /// An OPDS catalog, by the URL of its root feed.
    public static func opds(name: String, url: String) -> SourceRegistration {
      SourceRegistration(name: name, kind: .opds, location: url)
    }

    /// The key `location` is kept under.
    var locationKey: String { kind == .folder ? "root" : "url" }

    init?(node: Node) {
      let mapping = node.mapping
      guard let name = YAMLNodes.text(mapping?["name"]),
        let kind = YAMLNodes.text(mapping?["kind"]).flatMap(SourceKind.init(rawValue:))
      else { return nil }
      let key = kind == .folder ? "root" : "url"
      guard let location = YAMLNodes.text(mapping?[key]) else { return nil }
      self.init(name: name, kind: kind, location: location)
    }

    var node: Node {
      YAMLNodes.mapping([
        ("name", YAMLNodes.string(name)), ("kind", YAMLNodes.string(kind.rawValue)),
        (locationKey, YAMLNodes.string(location)),
      ])
    }
  }
}
