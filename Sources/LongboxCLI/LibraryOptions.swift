//
// LibraryOptions.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

/// The `--library` option every command that works on a library takes.
struct LibraryOptions: ParsableArguments {
  @Option(
    name: .long,
    help:
      "The library folder (default: the current folder if it's a library, else $LONGBOX_LIBRARY, else ~/Movies/Longbox).",
    completion: .directory)
  var library: String?

  /// The library folder asked for.
  var libraryURL: URL {
    library.map { URL(filePath: ($0 as NSString).expandingTildeInPath) } ?? Longbox.Library.defaultLocation()
  }

  /// Opens the library.
  func open() throws -> Longbox.Library {
    try Longbox.Library(at: libraryURL)
  }

  /// Opens the library's index, in the command-line tools' data folder.
  func index(of library: Longbox.Library) throws -> Longbox.Index {
    try Longbox.Index(at: Longbox.Index.defaultURL(libraryID: library.id))
  }
}
