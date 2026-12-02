//
// ListsNewCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct ListsNewCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "new", abstract: "Make a new, empty List.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The List's name.")
  var name: String

  func run() throws {
    let list = try options.open().createReadingList(named: name)
    print("Made List \(list.name)")
  }
}
