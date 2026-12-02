//
// SmartList.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox {
  /// A saved search, kept in `_longbox/smart-lists/<slug>.yml`.
  public struct SmartList: Equatable, Sendable {
    /// The list's file name, without `.yml`.
    public var slug: String
    public var name: String
    /// The search, in ``SearchQuery`` syntax.
    public var query: String
    public var created: Date?
    public var updated: Date?

    public init(slug: String, name: String, query: String, created: Date? = nil, updated: Date? = nil) {
      self.slug = slug
      self.name = name
      self.query = query
      self.created = created
      self.updated = updated
    }

    /// The list in the YAML text of its file.
    public init(slug: String, yaml: String) throws {
      let mapping = try YAMLNodes.mapping(fromYAML: yaml)
      self.init(
        slug: slug,
        name: YAMLNodes.text(mapping["name"]) ?? slug,
        query: YAMLNodes.text(mapping["query"]) ?? "",
        created: YAMLNodes.time(mapping["created"]),
        updated: YAMLNodes.time(mapping["updated"])
      )
    }

    /// The YAML text of the list's file.
    public func yaml() throws -> String {
      var pairs: [(String, Node)] = [("name", YAMLNodes.string(name)), ("query", YAMLNodes.string(query))]
      if let created { pairs.append(("created", YAMLNodes.time(created))) }
      if let updated { pairs.append(("updated", YAMLNodes.time(updated))) }
      return try YAMLNodes.serialized(YAMLNodes.mapping(pairs))
    }
  }
}
