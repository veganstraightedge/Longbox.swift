//
// SmartListsDeleteCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SmartListsDeleteCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "delete", abstract: "Delete a smart list.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The smart list's name.")
  var name: String

  func run() throws {
    try options.open().deleteSmartList(named: name)
  }
}
