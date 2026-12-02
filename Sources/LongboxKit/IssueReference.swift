//
// IssueReference.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox {
  /// Clues that point at one issue, kept in Lists, favorites, progress and pending changes, so the
  /// issue can be found again after it's renamed or moved.
  public struct IssueReference: Equatable, Hashable, Sendable {
    /// The id of the content root the issue was in.
    public var root: String?

    /// The issue's path in that content root, `/`-separated.
    public var path: String?

    /// The file's size in bytes.
    public var size: Int?

    /// The file's ``Fingerprint``.
    public var fingerprint: String?

    /// The issue's ids in the online comic databases.
    public var identifiers: MetadataIdentifiers

    public init(
      root: String? = nil, path: String? = nil, size: Int? = nil, fingerprint: String? = nil,
      identifiers: MetadataIdentifiers = MetadataIdentifiers()
    ) {
      self.root = root
      self.path = path
      self.size = size
      self.fingerprint = fingerprint
      self.identifiers = identifiers
    }

    /// The reference in a YAML mapping, as Longbox writes it.
    init(node: Node?) {
      let mapping = node?.mapping
      self.init(
        root: YAMLNodes.text(mapping?["root"]),
        path: YAMLNodes.text(mapping?["path"]),
        size: YAMLNodes.text(mapping?["size"]).flatMap { Int($0) },
        fingerprint: YAMLNodes.text(mapping?["fingerprint"]),
        identifiers: MetadataIdentifiers(
          metron: YAMLNodes.text(mapping?["metron"]),
          comicVine: YAMLNodes.text(mapping?["comic_vine"]),
          grandComicsDatabase: YAMLNodes.text(mapping?["gcd"])
        )
      )
    }

    /// The reference as a YAML mapping, leaving out what it doesn't have.
    var node: Node {
      var pairs: [(String, Node)] = []
      if let root { pairs.append(("root", YAMLNodes.string(root))) }
      if let path { pairs.append(("path", YAMLNodes.string(path))) }
      if let size { pairs.append(("size", YAMLNodes.integer(size))) }
      if let fingerprint { pairs.append(("fingerprint", YAMLNodes.string(fingerprint))) }
      if let metron = identifiers.metron { pairs.append(("metron", YAMLNodes.string(metron))) }
      if let comicVine = identifiers.comicVine { pairs.append(("comic_vine", YAMLNodes.string(comicVine))) }
      if let gcd = identifiers.grandComicsDatabase { pairs.append(("gcd", YAMLNodes.string(gcd))) }
      return YAMLNodes.mapping(pairs)
    }
  }
}
