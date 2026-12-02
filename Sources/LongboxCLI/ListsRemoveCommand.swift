//
// ListsRemoveCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct ListsRemoveCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "remove", abstract: "Remove an item from a List.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The List's name.")
  var name: String

  @Argument(help: "The item's number, as `lists show` numbers it.")
  var index: Int

  func run() throws {
    let library = try options.open()
    var list = try library.readingList(named: name)
    try list.removeItem(at: index - 1)
    try library.save(&list)
  }
}
