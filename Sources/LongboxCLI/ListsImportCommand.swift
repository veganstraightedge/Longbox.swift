//
// ListsImportCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct ListsImportCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "import", abstract: "Make a List from a ComicRack reading list (.cbl).")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The .cbl file.", completion: .file(extensions: ["cbl"]))
  var file: String

  @Option(help: "The List's name (default: the reading list's own).")
  var name: String?

  func run() throws {
    let library = try options.open()
    let comicRack = Longbox.ComicRackList(library: library, index: try options.index(of: library))
    let imported = try comicRack.importList(
      from: URL(filePath: (file as NSString).expandingTildeInPath), name: name)
    print(
      "Made the List \(imported.list.name): \(imported.list.items.count) books, \(imported.unresolved.count) not found")
    imported.unresolved.forEach { print("  \($0)") }
  }
}
