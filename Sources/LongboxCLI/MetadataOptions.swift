//
// MetadataOptions.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

/// The issues and options `metadata fetch` and `metadata apply` take.
struct MetadataOptions: ParsableArguments {
  @Argument(help: "Comic files in the library.", completion: .file())
  var files: [String]

  @Option(help: "The id of the match to use, as `metadata fetch` lists it.")
  var match: String?

  @Flag(help: "Use only what's in the cache, without asking the online databases.")
  var offline = false

  /// The lookup: through the cache, with the online sources unless offline.
  func lookup() throws -> Longbox.MetadataLookup {
    let lookup = Longbox.MetadataLookup(credentials: offline ? Longbox.Credentials() : try Longbox.Credentials.load())
    return offline ? Longbox.MetadataLookup(local: lookup.local, online: []) : lookup
  }

  /// The comic files, as URLs.
  var urls: [URL] { files.map { URL(filePath: ($0 as NSString).expandingTildeInPath) } }
}
