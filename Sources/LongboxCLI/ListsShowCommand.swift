//
// ListsShowCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct ListsShowCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "show", abstract: "Show a List's issues, numbered.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The List's name.")
  var name: String

  func run() throws {
    let library = try options.open()
    let index = try options.index(of: library)
    let list = try library.readingList(named: name)
    for (position, item) in list.items.enumerated() {
      let line =
        try index.resolve(item).map { IssueLine.path(of: $0, in: library) }
        ?? "(missing) \(item.root ?? "?"):\(item.path ?? "?")"
      print("\(position + 1). \(line)")
    }
  }
}
