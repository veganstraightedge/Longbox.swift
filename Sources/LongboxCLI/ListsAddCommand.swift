//
// ListsAddCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct ListsAddCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "add", abstract: "Add comic files to the end of a List.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The List's name.")
  var name: String

  @Argument(help: "Comic files in the library.", completion: .file())
  var files: [String]

  func run() throws {
    let library = try options.open()
    let index = try options.index(of: library)
    var list = try library.readingList(named: name)
    for file in files {
      let url = URL(filePath: (file as NSString).expandingTildeInPath)
      list.items.append(try library.issue(atFile: url, index: index).reference)
    }
    try library.save(&list)
    print("Added \(files.count) to \(list.name)")
  }
}
