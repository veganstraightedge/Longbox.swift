//
// Library+SmartLists.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// The library's smart lists, sorted by name.
  public func smartLists() throws -> [Longbox.SmartList] {
    let files = smartListFiles
    return try files.slugs().compactMap { slug in
      try files.text(slug: slug).map { try Longbox.SmartList(slug: slug, yaml: $0) }
    }
    .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }

  /// The smart list named `name` (in any case), or whose slug is `name`.
  ///
  /// - Throws: ``LongboxError/noSuchList(_:)`` when there's none.
  public func smartList(named name: String) throws -> Longbox.SmartList {
    let lists = try smartLists()
    guard
      let list = lists.first(where: { $0.name.lowercased() == name.lowercased() }) ?? lists.first(where: { $0.slug == name })
    else { throw LongboxError.noSuchList(name) }
    return list
  }

  /// Saves the search `query` as a new smart list named `name`.
  ///
  /// - Throws: ``LongboxError/invalidQuery(_:)`` when the query can't be read.
  @discardableResult
  public func createSmartList(named name: String, query: String) throws -> Longbox.SmartList {
    _ = try Longbox.SearchQuery(query)
    let slug = Longbox.Slug.make(name, avoiding: Set(try smartListFiles.slugs()))
    var list = Longbox.SmartList(slug: slug, name: name, query: query, created: Date())
    try save(&list)
    return list
  }

  /// Writes `list` to its file, restamping `updated`.
  public func save(_ list: inout Longbox.SmartList) throws {
    list.updated = Date()
    if list.created == nil { list.created = list.updated }
    try smartListFiles.write(list.yaml(), slug: list.slug)
  }

  /// Removes the smart list named `name`.
  public func deleteSmartList(named name: String) throws {
    try smartListFiles.remove(slug: smartList(named: name).slug)
  }

  /// The issues that the search of `list` finds in `index`.
  public func issues(in list: Longbox.SmartList, index: Longbox.Index) throws -> [Longbox.IssueDetails] {
    try search(Longbox.SearchQuery(list.query), in: index)
  }

  /// The issues `query` finds in `index`, with `read:` answered from the library's progress.
  public func search(_ query: Longbox.SearchQuery, in index: Longbox.Index) throws -> [Longbox.IssueDetails] {
    let needsProgress = query.terms.contains { if case .field(.read, _) = $0 { true } else { false } }
    return try index.search(query, readIssues: needsProgress ? readIssueIDs(in: index) : [])
  }

  private var smartListFiles: StateFiles { StateFiles(folder: stateFolder.appending(path: "smart-lists")) }
}
