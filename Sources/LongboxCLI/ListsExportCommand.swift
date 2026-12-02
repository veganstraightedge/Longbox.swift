//
// ListsExportCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct ListsExportCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "export", abstract: "Write a List as a ComicRack reading list (.cbl).")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The List's name.")
  var name: String

  @Argument(help: "The .cbl file to write.", completion: .file(extensions: ["cbl"]))
  var file: String

  func run() throws {
    let library = try options.open()
    let comicRack = Longbox.ComicRackList(library: library, index: try options.index(of: library))
    let exported = try comicRack.export(
      library.readingList(named: name), to: URL(filePath: (file as NSString).expandingTildeInPath))
    print("Wrote \(exported.written) books to \(file), leaving out \(exported.leftOut) missing")
  }
}
