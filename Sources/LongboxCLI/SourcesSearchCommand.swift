//
// SourcesSearchCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SourcesSearchCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "search", abstract: "Search every source (the first page of each), listing each item's source and id.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "What to search for.")
  var query: [String]

  func run() async throws {
    let found = try await options.open().search(
      sources: query.joined(separator: " "), credentials: try Longbox.Credentials.load())
    for result in found {
      print("\(result.source): \(result.item.id)")
    }
  }
}
