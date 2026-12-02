//
// SourcesSearchCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SourcesSearchCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "search", abstract: "Search a source, listing each item's id and title.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The source's name.")
  var name: String

  @Argument(help: "What to search for.")
  var query: [String]

  func run() async throws {
    let source = try options.open().source(named: name)
    var cursor: String?
    repeat {
      let listing = try await source.search(for: query.joined(separator: " "), cursor: cursor)
      for item in listing.items {
        print("\(item.id)\t\(item.title)")
      }
      cursor = listing.nextCursor
    } while cursor != nil
  }
}
