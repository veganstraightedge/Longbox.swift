//
// FolderListing.swift
// LongboxKit
//

import Foundation

/// Lists what's in a folder, the way Longbox looks at folders.
enum FolderListing {
  /// The sorted names of the folders in `folder`, leaving out hidden ones, or none when it isn't there.
  static func folderNames(in folder: URL) throws -> [String] {
    guard FileManager.default.fileExists(atPath: folder.path) else { return [] }
    let contents = try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
    return
      contents
      .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
      .map(\.lastPathComponent)
      .sorted()
  }
}
