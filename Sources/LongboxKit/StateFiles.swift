//
// StateFiles.swift
// LongboxKit
//

import Foundation

/// Reads and writes the YAML files in a folder of `_longbox/`, one per slug.
struct StateFiles {
  /// The folder, such as `_longbox/lists/`.
  let folder: URL

  /// The slugs of the files in the folder, sorted.
  func slugs() throws -> [String] {
    guard FileManager.default.fileExists(atPath: folder.path) else { return [] }
    return try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
      .filter { $0.pathExtension == "yml" && !$0.lastPathComponent.hasPrefix(".") }
      .map { $0.deletingPathExtension().lastPathComponent }
      .sorted()
  }

  /// The text of the file for `slug`, or nil when there's none.
  func text(slug: String) throws -> String? {
    let file = url(slug: slug)
    guard FileManager.default.fileExists(atPath: file.path) else { return nil }
    return try String(contentsOf: file, encoding: .utf8)
  }

  /// Writes `text` to the file for `slug`, making the folder if needed.
  func write(_ text: String, slug: String) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try text.write(to: url(slug: slug), atomically: true, encoding: .utf8)
  }

  /// Removes the file for `slug`.
  func remove(slug: String) throws {
    try FileManager.default.removeItem(at: url(slug: slug))
  }

  /// The file for `slug`.
  func url(slug: String) -> URL {
    folder.appending(path: "\(slug).yml")
  }
}
