//
// Library+Scan.swift
// LongboxKit
//

import ComicBook
import Foundation

extension Longbox.Library {
  /// Brings `index` up to date with the comic files in each reachable content root.
  ///
  /// Only files whose size or modification time changed are read again. Rows of files gone from a
  /// reachable root are removed; rows of unreachable roots are left alone, so the library can still
  /// be browsed and searched. Reachable roots other than the metadata root get their marker and
  /// backup refreshed.
  ///
  /// With `covers`, each comic without a cover thumbnail beside the index gets one:
  /// `covers/<fingerprint>.jpg`, its longest side 600 px, from its first page. A comic whose cover
  /// can't be read gets none.
  @discardableResult
  public func scan(into index: Longbox.Index, covers: Bool = true) throws -> Longbox.ScanReport {
    var report = Longbox.ScanReport()
    let cleaner = configuration.filenameCleaner
    try refreshMarkersAndBackups()

    for root in configuration.contentRoots {
      guard isReachable(root) else {
        report.unreachableRoots.append(root.id)
        continue
      }

      var known = Dictionary(uniqueKeysWithValues: try index.issues(root: root.id).map { ($0.path, $0) })
      for (file, path) in try comicFiles(in: root) {
        let existing = known.removeValue(forKey: path)
        let values = try file.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
        let modified = values.contentModificationDate?.timeIntervalSince1970 ?? 0
        var fingerprint = existing?.fingerprint
        if let existing, existing.size == values.fileSize, existing.modified == modified {
          report.unchanged += 1
        } else {
          let details = try Longbox.IssueDetails.read(file, root: root.id, path: path, cleaner: cleaner)
          try index.save(details)
          fingerprint = details.fingerprint
          if existing == nil { report.added += 1 } else { report.updated += 1 }
        }
        if covers, let fingerprint, try Self.makeCover(of: file, at: index.coverURL(fingerprint: fingerprint)) {
          report.covers += 1
        }
      }

      for path in known.keys {
        try index.remove(root: root.id, path: path)
        report.removed += 1
      }
      try index.recordScan(of: root, at: Date())
    }
    return report
  }

  /// Writes the cover thumbnail of `file` to `cover` unless it's there; whether one was made.
  private static func makeCover(of file: URL, at cover: URL) throws -> Bool {
    guard !FileManager.default.fileExists(atPath: cover.path),
      let thumbnail = try? ComicBook(path: file.path).coverThumbnail()
    else { return false }
    try FileManager.default.createDirectory(at: cover.deletingLastPathComponent(), withIntermediateDirectories: true)
    try thumbnail.write(to: cover, options: .atomic)
    return true
  }

  /// The comic files in a content root, with their `/`-separated paths in it.
  ///
  /// Hidden files and folders, anything named `_longbox…`, and `Scripts/` folders are skipped, at
  /// any depth.
  public func comicFiles(in root: Longbox.ContentRoot) throws -> [(url: URL, path: String)] {
    let folder = url(of: root)
    let prefixLength = folder.standardizedFileURL.pathComponents.count
    guard
      let enumerator = FileManager.default.enumerator(
        at: folder, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
    else { return [] }

    var files: [(url: URL, path: String)] = []
    for case let file as URL in enumerator {
      let components = Array(file.standardizedFileURL.pathComponents.dropFirst(prefixLength))
      let name = file.lastPathComponent
      let isDirectory = (try? file.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false

      if name.hasPrefix("_longbox") || (name == "Scripts" && isDirectory) {
        if isDirectory { enumerator.skipDescendants() }
        continue
      }
      guard !isDirectory, Longbox.IssueDetails.comicExtensions.contains(file.pathExtension.lowercased()) else {
        continue
      }
      files.append((file, components.joined(separator: "/")))
    }
    return files.sorted { $0.path < $1.path }
  }
}
