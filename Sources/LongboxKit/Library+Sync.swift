//
// Library+Sync.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// Backs the whole library up to `destination`, which becomes a library of its own with the same id.
  ///
  /// The metadata root's files go to `destination/`, and each other reachable content root to
  /// `destination/<root id>/`. It's one-way and add-or-update only: a file is copied when it's
  /// missing at the destination or differs in size or modification time, and nothing at the
  /// destination is ever deleted. The copy's `_longbox.yml` points at its own folders, and this
  /// library's `last_synced` is stamped.
  ///
  /// - Throws: ``LongboxError/destinationInsideLibrary(_:)`` when `destination` is inside the library.
  @discardableResult
  public mutating func sync(to destination: URL) throws -> Longbox.SyncReport {
    let destination = destination.standardizedFileURL
    let folders = [metadataRoot] + configuration.contentRoots.map { url(of: $0) }
    for folder in folders where Self.isInside(destination, folder) {
      throw LongboxError.destinationInsideLibrary(destination.path)
    }

    var report = Longbox.SyncReport()
    configuration.lastSynced = Date()
    try save()

    try Self.copyTree(from: metadataRoot, to: destination, skippingMarkers: false, report: &report)
    var copiedRoots: [Longbox.ContentRoot] = []
    for root in configuration.contentRoots {
      if isMetadataRoot(root) {
        copiedRoots.append(Longbox.ContentRoot(id: root.id, path: "."))
      } else if isReachable(root) {
        try Self.copyTree(
          from: url(of: root), to: destination.appending(path: root.id), skippingMarkers: true, report: &report)
        copiedRoots.append(Longbox.ContentRoot(id: root.id, path: root.id))
      } else {
        report.unreachableRoots.append(root.id)
        copiedRoots.append(Longbox.ContentRoot(id: root.id, path: root.id))
      }
    }

    var copy = configuration
    copy.contentRoots = copiedRoots
    try copy.yaml().write(
      to: destination.appending(path: Self.configurationFilename), atomically: true, encoding: .utf8)
    return report
  }

  // MARK: - Private

  /// Whether two modification times are the same, to the millisecond: setting a file's time can
  /// lose the nanoseconds a file system keeps.
  private static func isSameTime(_ first: Date?, _ second: Date?) -> Bool {
    guard let first, let second else { return false }
    return abs(first.timeIntervalSince(second)) < 0.001
  }

  private static func isInside(_ folder: URL, _ parent: URL) -> Bool {
    let parentComponents = parent.standardizedFileURL.pathComponents
    let components = folder.standardizedFileURL.pathComponents
    return components.count >= parentComponents.count && Array(components.prefix(parentComponents.count)) == parentComponents
  }

  /// Copies every file under `source` that's new or changed to the same place under `destination`,
  /// leaving out hidden files, and with `skippingMarkers`, a content root's marker and backup.
  private static func copyTree(
    from source: URL, to destination: URL, skippingMarkers: Bool, report: inout Longbox.SyncReport
  ) throws {
    let fileManager = FileManager.default
    let keys: [URLResourceKey] = [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey]
    guard let enumerator = fileManager.enumerator(at: source, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles])
    else { return }
    let prefixLength = source.standardizedFileURL.pathComponents.count

    for case let file as URL in enumerator {
      let components = Array(file.standardizedFileURL.pathComponents.dropFirst(prefixLength))
      let values = try file.resourceValues(forKeys: Set(keys))
      if skippingMarkers, components.count == 1,
        [Longbox.ContentRootMarker.filename, Longbox.ContentRootMarker.backupFolderName].contains(components[0])
      {
        if values.isDirectory == true { enumerator.skipDescendants() }
        continue
      }
      let target = destination.appending(path: components.joined(separator: "/"))
      if values.isDirectory == true {
        try fileManager.createDirectory(at: target, withIntermediateDirectories: true)
        continue
      }

      let existing = try? target.resourceValues(forKeys: Set(keys))
      if let existing, existing.fileSize == values.fileSize,
        Self.isSameTime(existing.contentModificationDate, values.contentModificationDate)
      {
        report.unchanged += 1
        continue
      }
      try fileManager.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
      if existing != nil { try fileManager.removeItem(at: target) }
      try fileManager.copyItem(at: file, to: target)
      if let modified = values.contentModificationDate {
        try fileManager.setAttributes([.modificationDate: modified], ofItemAtPath: target.path)
      }
      report.copied += 1
    }
  }
}
