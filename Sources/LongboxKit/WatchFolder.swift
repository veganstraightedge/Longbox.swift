//
// WatchFolder.swift
// LongboxKit
//

import Foundation

extension Longbox {
  /// Imports comics that land in a folder, such as Mylar3's or Kapowarr's completed-download
  /// folder: a leaf adapter at the edge, so Longbox depends on no *arr app.
  ///
  /// It polls the folder (and the folders in it). A comic file is imported, then the library
  /// organized when its `organize` setting is on, once its size is the same two polls running, so a
  /// half-written download isn't taken. Hidden files and folders and partial downloads (`.part`,
  /// `.!qB`, `.tmp`, `.crdownload`) are skipped, and each file is imported once.
  public struct WatchFolder {
    /// Seconds between polls unless told otherwise.
    public static let defaultInterval = 30

    /// The extensions of partial downloads, lowercase.
    public static let partialExtensions: Set<String> = ["!qb", "crdownload", "part", "tmp"]

    public let library: Library
    public let folder: URL
    /// Whether to move files in rather than copy them.
    public let move: Bool
    private var sizes: [String: Int] = [:]
    private var imported: Set<String> = []

    public init(library: Library, folder: URL, move: Bool) {
      self.library = library
      self.folder = folder.standardizedFileURL
      self.move = move
    }

    /// Looks once, and imports what has settled into `index`.
    public mutating func poll(index: Index) throws -> [ImportResult] {
      let current = try comicSizes()
      let settled = current.filter { sizes[$0.key] == $0.value && !imported.contains($0.key) }.keys.sorted()
      sizes = current
      guard !settled.isEmpty else { return [] }

      imported.formUnion(settled)
      let results = try library.importFiles(settled.map { URL(filePath: $0) }, move: move, index: index)
      if library.configuration.organize { try library.organize(index: index, dryRun: false) }
      return results
    }

    /// Polls every `interval` seconds, handing each poll's results that aren't empty to `onResults`,
    /// until the task is cancelled or it has polled `polls` times. `wait` waits between polls.
    nonisolated(nonsending) public mutating func run(
      index: Index, interval: Int = defaultInterval, polls: Int? = nil,
      wait: (Int) async throws -> Void = { try await Task.sleep(for: .seconds($0)) },
      onResults: ([ImportResult]) -> Void
    ) async throws {
      var count = 0
      while true {
        let results = try poll(index: index)
        if !results.isEmpty { onResults(results) }
        count += 1
        if let polls, count >= polls { return }
        try Task.checkCancellation()
        try await wait(interval)
      }
    }

    /// The size of each comic file in the folder now, by path.
    private func comicSizes() throws -> [String: Int] {
      var isDirectory: ObjCBool = false
      guard FileManager.default.fileExists(atPath: folder.path, isDirectory: &isDirectory), isDirectory.boolValue,
        let enumerator = FileManager.default.enumerator(
          at: folder, includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey], options: [.skipsHiddenFiles])
      else { return [:] }

      var found: [String: Int] = [:]
      for case let file as URL in enumerator {
        let values = try file.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        let fileExtension = file.pathExtension.lowercased()
        guard values.isRegularFile == true, IssueDetails.comicExtensions.contains(fileExtension),
          !Self.partialExtensions.contains(fileExtension)
        else { continue }
        found[file.standardizedFileURL.path] = values.fileSize ?? 0
      }
      return found
    }
  }
}
