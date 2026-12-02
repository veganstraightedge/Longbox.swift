//
// ReadingList.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox {
  /// A List: an ordered list of issues, kept in `_longbox/lists/<slug>.yml`.
  ///
  /// An issue may be in it more than once.
  public struct ReadingList: Equatable, Sendable {
    /// The list's file name, without `.yml`.
    public var slug: String
    public var name: String
    public var created: Date?
    public var updated: Date?
    /// The issues, in order.
    public var items: [IssueReference]

    public init(slug: String, name: String, created: Date? = nil, updated: Date? = nil, items: [IssueReference] = []) {
      self.slug = slug
      self.name = name
      self.created = created
      self.updated = updated
      self.items = items
    }

    /// The list in the YAML text of its file.
    public init(slug: String, yaml: String) throws {
      let mapping = try YAMLNodes.mapping(fromYAML: yaml)
      self.init(
        slug: slug,
        name: YAMLNodes.text(mapping["name"]) ?? slug,
        created: YAMLNodes.time(mapping["created"]),
        updated: YAMLNodes.time(mapping["updated"]),
        items: mapping["items"]?.sequence?.map { IssueReference(node: $0) } ?? []
      )
    }

    /// The YAML text of the list's file.
    public func yaml() throws -> String {
      var pairs: [(String, Node)] = [("name", YAMLNodes.string(name))]
      if let created { pairs.append(("created", YAMLNodes.time(created))) }
      if let updated { pairs.append(("updated", YAMLNodes.time(updated))) }
      pairs.append(("items", Node(items.map(\.node))))
      return try YAMLNodes.serialized(YAMLNodes.mapping(pairs))
    }

    /// Removes the item at `index`, counting from 0.
    public mutating func removeItem(at index: Int) throws {
      guard items.indices.contains(index) else { throw LongboxError.noSuchListItem(index) }
      items.remove(at: index)
    }

    /// Moves the item at `source` to `destination`, both counting from 0.
    public mutating func moveItem(from source: Int, to destination: Int) throws {
      guard items.indices.contains(source) else { throw LongboxError.noSuchListItem(source) }
      guard items.indices.contains(destination) else { throw LongboxError.noSuchListItem(destination) }
      let item = items.remove(at: source)
      items.insert(item, at: destination)
    }
  }
}
