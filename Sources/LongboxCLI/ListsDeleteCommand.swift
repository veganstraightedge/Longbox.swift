//
// ListsDeleteCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct ListsDeleteCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "delete", abstract: "Delete a List.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The List's name.")
  var name: String

  func run() throws {
    try options.open().deleteReadingList(named: name)
  }
}
