//
// SmartListsNewCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SmartListsNewCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "new", abstract: "Save a search as a smart list.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The smart list's name.")
  var name: String

  @Argument(help: "Search terms: field:value, or text.")
  var query: [String]

  func run() throws {
    let text = try Longbox.SearchQuery(arguments: query).text
    let list = try options.open().createSmartList(named: name, query: text)
    print("Made smart list \(list.name): \(list.query)")
  }
}
