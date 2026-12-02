//
// ListsMoveCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct ListsMoveCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "move", abstract: "Move an item in a List.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The List's name.")
  var name: String

  @Argument(help: "The item's number, as `lists show` numbers it.")
  var from: Int

  @Argument(help: "The number it should have.")
  var to: Int

  func run() throws {
    let library = try options.open()
    var list = try library.readingList(named: name)
    try list.moveItem(from: from - 1, to: to - 1)
    try library.save(&list)
  }
}
