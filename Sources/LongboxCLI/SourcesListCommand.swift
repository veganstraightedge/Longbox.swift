//
// SourcesListCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SourcesListCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "list", abstract: "List the registered sources.")

  @OptionGroup var options: LibraryOptions

  func run() throws {
    for registration in try options.open().sourceRegistrations() {
      print("\(registration.name) (\(registration.kind.rawValue)): \(registration.location)")
    }
  }
}
