//
// SourcesRemoveCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SourcesRemoveCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "remove", abstract: "Remove a registered source.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The source's name.")
  var name: String

  func run() throws {
    try options.open().removeSource(named: name)
  }
}
