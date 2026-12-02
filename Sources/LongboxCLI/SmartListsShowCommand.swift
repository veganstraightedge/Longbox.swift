//
// SmartListsShowCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SmartListsShowCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "show", abstract: "Show the issues a smart list finds.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The smart list's name.")
  var name: String

  func run() throws {
    let library = try options.open()
    let list = try library.smartList(named: name)
    for issue in try library.issues(in: list, index: options.index(of: library)) {
      print(IssueLine.path(of: issue, in: library))
    }
  }
}
