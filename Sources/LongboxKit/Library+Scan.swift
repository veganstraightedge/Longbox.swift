//
// Library+Scan.swift
// LongboxKit
//

import ComicBook
import Foundation

extension Longbox.Library {
  /// How many files a scan looks at between commits, progress reports and cancellation checks.
  public static let scanBatchSize = 200

  /// Brings `index` up to date with the comic files in each reachable content root.
  ///
  /// Only files whose size or modification time changed are read again. Rows of files gone from a
  /// reachable root are removed; rows of unreachable roots are left alone, so the library can still
  /// be browsed and searched. Reachable roots other than the metadata root get their marker and
  /// backup refreshed.
  ///
  /// With `covers`, each comic without a cover thumbnail beside the index gets one:
  /// `covers/<fingerprint>.jpg`, its longest side 600 px, from its first page. A comic whose cover
  /// can't be read gets none. Thumbnails of files no longer in the index are removed.
  @discardableResult
  public func scan(into index: Longbox.Index, covers: Bool = true) throws -> Longbox.ScanReport {
    var state = try startScan(into: index, covers: covers)
    while !state.isDone {
      try index.inTransaction { try scanBatch(&state, size: Self.scanBatchSize, into: index) }
    }
    return try finishScan(state, into: index)
  }

  /// Scans as ``scan(into:covers:)`` does, a batch of `batchSize` files at a time, committing each
  /// batch, reporting `progress` after it, and letting other work run between batches.
  ///
  /// When the task is cancelled, it stops after the batch at hand, keeping what it has indexed, and
  /// throws `CancellationError`; rows of files gone are only removed by a scan that finishes.
  ///
  /// It runs on the caller's actor (it's `nonisolated(nonsending)`), so an actor that owns the
  /// library and its index can call it without sending them anywhere.
  @discardableResult
  nonisolated(nonsending) public func scan(
    into index: Longbox.Index, covers: Bool = true, batchSize: Int = scanBatchSize,
    progress: @Sendable (Longbox.ScanProgress) -> Void
  ) async throws -> Longbox.ScanReport {
    var state = try startScan(into: index, covers: covers)
    while !state.isDone {
      try index.inTransaction { try scanBatch(&state, size: max(batchSize, 1), into: index) }
      progress(state.progress)
      try Task.checkCancellation()
      await Task.yield()
    }
    return try finishScan(state, into: index)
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

  // MARK: - Private

  /// Refreshes markers, and lists the files of every reachable root.
  private func startScan(into index: Longbox.Index, covers: Bool) throws -> Longbox.ScanState {
    try refreshMarkersAndBackups()
    var files: [(root: Longbox.ContentRoot, url: URL, path: String)] = []
    var roots: [Longbox.ContentRoot] = []
    var unseen: [String: [String: Longbox.IssueDetails]] = [:]
    var movedAdded: [String: Double] = [:]
    var unreachable: [String] = []

    for root in configuration.contentRoots {
      guard isReachable(root) else {
        unreachable.append(root.id)
        continue
      }
      roots.append(root)
      let known = Dictionary(uniqueKeysWithValues: try index.issues(root: root.id).map { ($0.path, $0) })
      let found = try comicFiles(in: root)
      let foundPaths = Set(found.map(\.path))
      for gone in known.values where !foundPaths.contains(gone.path) {
        guard let added = gone.added else { continue }
        movedAdded[Longbox.ScanState.movedKey(root: root.id, fingerprint: gone.fingerprint, size: gone.size)] = added
      }
      unseen[root.id] = known
      files += found.map { (root, $0.url, $0.path) }
    }

    var state = Longbox.ScanState(
      files: files, roots: roots, cleaner: configuration.filenameCleaner, covers: covers, unseen: unseen)
    state.movedAdded = movedAdded
    state.report.unreachableRoots = unreachable
    return state
  }

  /// Looks at the next `size` files.
  private func scanBatch(_ state: inout Longbox.ScanState, size: Int, into index: Longbox.Index) throws {
    let end = min(state.next + size, state.files.count)
    for (root, file, path) in state.files[state.next..<end] {
      let existing = state.unseen[root.id]?.removeValue(forKey: path)
      let values = try file.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
      let modified = values.contentModificationDate?.timeIntervalSince1970 ?? 0
      var fingerprint = existing?.fingerprint
      if let existing, existing.size == values.fileSize, existing.modified == modified {
        state.report.unchanged += 1
      } else {
        var details = try Longbox.IssueDetails.read(file, root: root.id, path: path, cleaner: state.cleaner)
        if existing == nil {
          let key = Longbox.ScanState.movedKey(root: root.id, fingerprint: details.fingerprint, size: details.size)
          details.added = state.movedAdded[key]
        }
        try index.save(details)
        fingerprint = details.fingerprint
        if existing == nil { state.report.added += 1 } else { state.report.updated += 1 }
      }
      if state.covers, let fingerprint, try Self.makeCover(of: file, at: index.coverURL(fingerprint: fingerprint)) {
        state.report.covers += 1
      }
    }
    state.next = end
  }

  /// Removes the rows of files gone from the reachable roots, notes the scan, and removes covers
  /// no row needs.
  private func finishScan(_ state: Longbox.ScanState, into index: Longbox.Index) throws -> Longbox.ScanReport {
    var report = state.report
    try index.inTransaction {
      for root in state.roots {
        for path in (state.unseen[root.id] ?? [:]).keys {
          try index.remove(root: root.id, path: path)
          report.removed += 1
        }
        try index.recordScan(of: root, at: Date())
      }
    }
    report.coversRemoved = try removeUnneededCovers(in: index)
    return report
  }

  /// Removes the cover thumbnails of fingerprints no indexed issue has; how many.
  private func removeUnneededCovers(in index: Longbox.Index) throws -> Int {
    let folder = index.coversFolder
    guard FileManager.default.fileExists(atPath: folder.path) else { return 0 }
    let needed = try index.fingerprints()
    var removed = 0
    for name in try FileManager.default.contentsOfDirectory(atPath: folder.path) where name.hasSuffix(".jpg") {
      guard !needed.contains(String(name.dropLast(4))) else { continue }
      try FileManager.default.removeItem(at: folder.appending(path: name))
      removed += 1
    }
    return removed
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
}
