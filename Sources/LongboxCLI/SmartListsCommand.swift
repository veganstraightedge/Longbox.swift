//
// SmartListsCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SmartListsCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "smart-lists",
    abstract: "Show the library's smart lists (saved searches), or change one.",
    subcommands: [SmartListsNewCommand.self, SmartListsShowCommand.self, SmartListsDeleteCommand.self]
  )

  @OptionGroup var options: LibraryOptions

  func run() throws {
    for list in try options.open().smartLists() {
      print("\(list.name): \(list.query)")
    }
  }
}
