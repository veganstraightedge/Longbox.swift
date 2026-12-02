//
// ListsCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct ListsCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "lists",
    abstract: "Show the library's Lists, or change one.",
    subcommands: [
      ListsNewCommand.self, ListsShowCommand.self, ListsAddCommand.self, ListsRemoveCommand.self,
      ListsMoveCommand.self, ListsDeleteCommand.self, ListsImportCommand.self, ListsExportCommand.self,
    ]
  )

  @OptionGroup var options: LibraryOptions

  func run() throws {
    for list in try options.open().readingLists() {
      print("\(list.name) (\(list.items.count))")
    }
  }
}
