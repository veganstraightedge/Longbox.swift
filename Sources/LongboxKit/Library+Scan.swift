//
// Library+Scan.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// Brings `index` up to date with the comic files in each reachable content root.
  ///
  /// Only files whose size or modification time changed are read again. Rows of files gone from a
  /// reachable root are removed; rows of unreachable roots are left alone, so the library can still
  /// be browsed and searched. Reachable roots other than the metadata root get their marker and
  /// backup refreshed.
  @discardableResult
  public func scan(into index: Longbox.Index) throws -> Longbox.ScanReport {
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
        if let existing, existing.size == values.fileSize, existing.modified == modified {
          report.unchanged += 1
          continue
        }

        try index.save(Longbox.IssueDetails.read(file, root: root.id, path: path, cleaner: cleaner))
        if existing == nil { report.added += 1 } else { report.updated += 1 }
      }

      for path in known.keys {
        try index.remove(root: root.id, path: path)
        report.removed += 1
      }
      try index.recordScan(of: root, at: Date())
    }
    return report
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
