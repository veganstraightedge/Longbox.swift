//
// ProgressEntry.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox {
  /// How far into one issue a person has read, kept in `_longbox/progress/<series-slug>.yml`.
  public struct ProgressEntry: Equatable, Sendable {
    /// The issue.
    public var reference: IssueReference
    /// The last page viewed, counting from 1.
    public var page: Int
    /// How many pages the issue has.
    public var pages: Int
    /// Whether the issue has been read: its last page was reached, or it was marked read.
    public var read: Bool
    public var updated: Date?

    public init(reference: IssueReference, page: Int, pages: Int, read: Bool, updated: Date? = nil) {
      self.reference = reference
      self.page = page
      self.pages = pages
      self.read = read
      self.updated = updated
    }

    init(node: Node) {
      let mapping = node.mapping
      self.init(
        reference: IssueReference(node: mapping?["ref"]),
        page: YAMLNodes.text(mapping?["page"]).flatMap { Int($0) } ?? 0,
        pages: YAMLNodes.text(mapping?["pages"]).flatMap { Int($0) } ?? 0,
        read: mapping?["read"]?.bool ?? false,
        updated: YAMLNodes.time(mapping?["updated"])
      )
    }

    var node: Node {
      var pairs: [(String, Node)] = [
        ("ref", reference.node), ("page", YAMLNodes.integer(page)), ("pages", YAMLNodes.integer(pages)),
        ("read", YAMLNodes.boolean(read)),
      ]
      if let updated { pairs.append(("updated", YAMLNodes.time(updated))) }
      return YAMLNodes.mapping(pairs)
    }
  }
}
