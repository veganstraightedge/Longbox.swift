//
// FavoritesCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct FavoritesCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "favorites",
    abstract: "Show the library's favorite issues, or add or remove some.",
    discussion: """
      longbox favorites                 show them
      longbox favorites add FILE…       make comic files favorites
      longbox favorites remove FILE…    stop them being favorites
      """
  )

  @OptionGroup var options: LibraryOptions

  @Argument(help: "add or remove.")
  var action: String?

  @Argument(help: "Comic files in the library.", completion: .file())
  var files: [String] = []

  func run() throws {
    let library = try options.open()
    let index = try options.index(of: library)
    guard let action else {
      for favorite in try library.favorites() {
        let line =
          try index.resolve(favorite).map { IssueLine.path(of: $0, in: library) }
          ?? "(missing) \(favorite.root ?? "?"):\(favorite.path ?? "?")"
        print(line)
      }
      return
    }
    guard ["add", "remove"].contains(action) else { throw ValidationError("Unknown action \(action): use add or remove") }
    guard !files.isEmpty else { throw ValidationError("No files given") }
    for file in files {
      let issue = try library.issue(atFile: URL(filePath: (file as NSString).expandingTildeInPath), index: index)
      try library.setFavorite(issue, action == "add")
    }
  }
}
