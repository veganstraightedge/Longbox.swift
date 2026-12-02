//
// Library+DefaultLocation.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// The library the command-line tools use when none is given: the current folder if it holds a
  /// `_longbox.yml`, else `$LONGBOX_LIBRARY`, else `~/Movies/Longbox`.
  public static func defaultLocation(
    currentDirectory: URL = URL(filePath: FileManager.default.currentDirectoryPath),
    environment: [String: String] = ProcessInfo.processInfo.environment
  ) -> URL {
    if FileManager.default.fileExists(atPath: currentDirectory.appending(path: configurationFilename).path) {
      return currentDirectory
    }
    if let library = environment["LONGBOX_LIBRARY"], !library.isEmpty {
      return URL(filePath: (library as NSString).expandingTildeInPath)
    }
    let home = environment["HOME"] ?? NSHomeDirectory()
    return URL(filePath: home).appending(path: "Movies/Longbox")
  }
}
