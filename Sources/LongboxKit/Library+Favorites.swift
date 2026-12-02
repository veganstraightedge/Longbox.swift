//
// Library+Favorites.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox.Library {
  /// The library's favorite issues, from `_longbox/favorites.yml`.
  public func favorites() throws -> [Longbox.IssueReference] {
    guard let yaml = try favoritesFile.text(slug: "favorites") else { return [] }
    return try YAMLNodes.mapping(fromYAML: yaml)["items"]?.sequence?.map { Longbox.IssueReference(node: $0) } ?? []
  }

  /// Whether `issue` is a favorite.
  public func isFavorite(_ issue: Longbox.IssueDetails) throws -> Bool {
    try favorites().contains { $0.matches(issue) }
  }

  /// Makes `issue` a favorite, or not.
  public func setFavorite(_ issue: Longbox.IssueDetails, _ isFavorite: Bool) throws {
    var items = try favorites().filter { !$0.matches(issue) }
    if isFavorite { items.append(issue.reference) }
    try writeFavorites(items)
  }

  /// Writes `items` as the favorites.
  func writeFavorites(_ items: [Longbox.IssueReference]) throws {
    let yaml = try YAMLNodes.serialized(YAMLNodes.mapping([("items", Node(items.map(\.node)))]))
    try favoritesFile.write(yaml, slug: "favorites")
  }

  private var favoritesFile: StateFiles { StateFiles(folder: stateFolder) }
}
