//
// Library+StoredPaths.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// Points the Lists, favorites and progress that stored the root and path of `old` at those of `new`.
  public func updateStoredPaths(from old: Longbox.IssueDetails, to new: Longbox.IssueDetails) throws {
    let moved = { (reference: Longbox.IssueReference) -> Longbox.IssueReference? in
      guard reference.root == old.root, reference.path == old.path else { return nil }
      var updated = reference
      updated.root = new.root
      updated.path = new.path
      return updated
    }

    for var list in try readingLists() {
      let items = list.items.map { moved($0) ?? $0 }
      guard items != list.items else { continue }
      list.items = items
      try save(&list)
    }

    let favorites = try favorites()
    let updatedFavorites = favorites.map { moved($0) ?? $0 }
    if updatedFavorites != favorites { try writeFavorites(updatedFavorites) }

    let entries = try progressEntries(series: old.series)
    let updatedEntries = entries.map { entry in
      var updated = entry
      updated.reference = moved(entry.reference) ?? entry.reference
      return updated
    }
    if updatedEntries != entries { try writeProgressEntries(updatedEntries, series: old.series) }
  }

  /// Removes `folder` and the folders above it that are left empty (or hold only hidden files), up
  /// to, but not including, a content root's `Inbox/` or `Publishers/` or the root itself.
  func removeFoldersLeftEmpty(from folder: URL, in rootFolder: URL) {
    let fileManager = FileManager.default
    let rootComponents = rootFolder.standardizedFileURL.pathComponents
    var current = folder.standardizedFileURL
    while current.pathComponents.count > rootComponents.count + 1,
      Array(current.pathComponents.prefix(rootComponents.count)) == rootComponents
    {
      guard let names = try? fileManager.contentsOfDirectory(atPath: current.path),
        names.allSatisfy({ $0.hasPrefix(".") })
      else { return }
      guard (try? fileManager.removeItem(at: current)) != nil else { return }
      current = current.deletingLastPathComponent()
    }
  }
}
