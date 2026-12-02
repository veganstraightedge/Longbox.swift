//
// Library+ReadingLists.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// The library's Lists, sorted by name.
  public func readingLists() throws -> [Longbox.ReadingList] {
    let files = listFiles
    return try files.slugs().compactMap { slug in
      try files.text(slug: slug).map { try Longbox.ReadingList(slug: slug, yaml: $0) }
    }
    .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }

  /// The List named `name` (in any case), or whose slug is `name`.
  ///
  /// - Throws: ``LongboxError/noSuchList(_:)`` when there's none.
  public func readingList(named name: String) throws -> Longbox.ReadingList {
    let lists = try readingLists()
    guard
      let list = lists.first(where: { $0.name.lowercased() == name.lowercased() }) ?? lists.first(where: { $0.slug == name })
    else { throw LongboxError.noSuchList(name) }
    return list
  }

  /// Makes a new, empty List named `name`, in a file of its own.
  @discardableResult
  public func createReadingList(named name: String) throws -> Longbox.ReadingList {
    let slug = Longbox.Slug.make(name, avoiding: Set(try listFiles.slugs()))
    var list = Longbox.ReadingList(slug: slug, name: name, created: Date())
    try save(&list)
    return list
  }

  /// Writes `list` to its file, restamping `updated`.
  public func save(_ list: inout Longbox.ReadingList) throws {
    list.updated = Date()
    if list.created == nil { list.created = list.updated }
    try listFiles.write(list.yaml(), slug: list.slug)
  }

  /// Removes the List named `name`.
  public func deleteReadingList(named name: String) throws {
    try listFiles.remove(slug: readingList(named: name).slug)
  }

  private var listFiles: StateFiles { StateFiles(folder: stateFolder.appending(path: "lists")) }
}
