//
// Library+Import.swift
// LongboxKit
//

import ComicBook
import Foundation

extension Longbox.Library {
  /// Copies, or with `move` moves, comic files into `Inbox/` of the inbox root, and indexes them.
  ///
  /// Formats that can't be written (`.cbr`, `.cba`, `.pdf`, `.epub`) are converted to `.cbz` on the
  /// way in. A file whose name is taken in `Inbox/`, or that isn't a comic, is skipped. Organize the
  /// library afterwards to move them into place.
  ///
  /// - Throws: ``LongboxError/unreachableContentRoot(_:)`` when the inbox root isn't reachable.
  @discardableResult
  public func importFiles(_ files: [URL], move: Bool, index: Longbox.Index) throws -> [Longbox.ImportResult] {
    let root = try contentRoot(id: configuration.inboxRoot ?? Longbox.Configuration.mainRootID)
    guard isReachable(root) else { throw LongboxError.unreachableContentRoot(root.id) }
    let inbox = url(of: root).appending(path: Self.inboxFolderName)
    try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)

    return try files.map { file in
      let fileExtension = file.pathExtension.lowercased()
      guard Longbox.IssueDetails.comicExtensions.contains(fileExtension) else {
        return Longbox.ImportResult(source: file, path: nil, outcome: .notAComic)
      }
      let converts = !Longbox.IssueDetails.writableExtensions.contains(fileExtension)
      let name = converts ? file.deletingPathExtension().lastPathComponent + ".cbz" : file.lastPathComponent
      let path = Self.inboxFolderName + "/" + name
      let destination = inbox.appending(path: name)
      guard !FileManager.default.fileExists(atPath: destination.path) else {
        return Longbox.ImportResult(source: file, path: path, outcome: .destinationExists)
      }

      do {
        if converts {
          try Self.convertToCBZ(file, at: destination)
          if move { try FileManager.default.removeItem(at: file) }
        } else if move {
          try FileManager.default.moveItem(at: file, to: destination)
        } else {
          try FileManager.default.copyItem(at: file, to: destination)
        }
      } catch {
        return Longbox.ImportResult(source: file, path: path, outcome: .failed(error.localizedDescription))
      }

      try index.save(
        Longbox.IssueDetails.read(destination, root: root.id, path: path, cleaner: configuration.filenameCleaner))
      return Longbox.ImportResult(source: file, path: path, outcome: .imported)
    }
  }

  /// Writes the comic `file` as a `.cbz` at `destination`, with everything in it.
  static func convertToCBZ(_ file: URL, at destination: URL) throws {
    let workFolder = FileManager.default.temporaryDirectory.appending(path: "longbox-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: workFolder) }
    let pages = workFolder.appending(path: "comic.cb")
    try ComicBook(path: file.path).extract(options: ComicBook.ExtractOptions(to: pages.path))
    try ComicBook.archive(pages.path, options: ComicBook.ArchiveOptions(to: destination.path, contents: .all))
  }
}
