//
// Library+Clean.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// Cleans the names of the comic files in `Inbox/`, as `issues.rb` did, with the library's tags,
  /// exceptions, publishers and aliases; with `dryRun`, only says what would be renamed.
  ///
  /// Files that would get the same name are reported and left alone, as is a file whose new name is
  /// taken. `index` follows the renames.
  ///
  /// - Throws: ``LongboxError/unreachableContentRoot(_:)`` when the inbox root isn't reachable.
  @discardableResult
  public func clean(index: Longbox.Index, dryRun: Bool) throws -> [Longbox.FileRename] {
    let root = try contentRoot(id: configuration.inboxRoot ?? Longbox.Configuration.mainRootID)
    guard isReachable(root) else { throw LongboxError.unreachableContentRoot(root.id) }
    let cleaner = configuration.filenameCleaner
    let inboxPrefix = Self.inboxFolderName + "/"

    var renames: [Longbox.FileRename] = []
    for (file, path) in try comicFiles(in: root) where path.hasPrefix(inboxPrefix) {
      let name = file.deletingPathExtension().lastPathComponent
      let cleaned = cleaner.clean(name)
      guard !cleaned.isEmpty, cleaned != name else { continue }
      let folder = (path as NSString).deletingLastPathComponent
      let newPath = folder + "/" + cleaned + "." + file.pathExtension
      let exists = FileManager.default.fileExists(atPath: url(of: root).appending(path: newPath).path)
      renames.append(
        Longbox.FileRename(root: root.id, path: path, newPath: newPath, outcome: exists ? .destinationExists : .rename))
    }

    let counts = Dictionary(grouping: renames, by: \.newPath).mapValues(\.count)
    for position in renames.indices where counts[renames[position].newPath, default: 0] > 1 {
      renames[position].outcome = .duplicate
    }

    if !dryRun {
      for rename in renames where rename.outcome == .rename {
        try renameFile(rename, in: root, index: index)
      }
    }
    return renames
  }

  private func renameFile(_ rename: Longbox.FileRename, in root: Longbox.ContentRoot, index: Longbox.Index) throws {
    if let issue = try index.issue(root: root.id, path: rename.path) {
      try move(issue, toRoot: root.id, path: rename.newPath, index: index)
    } else {
      let folder = url(of: root)
      try FileManager.default.moveItem(at: folder.appending(path: rename.path), to: folder.appending(path: rename.newPath))
    }
  }
}
