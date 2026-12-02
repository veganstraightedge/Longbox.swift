//
// PublishersCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct PublishersCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "publishers",
    abstract: "List the library's publishers, with how many issues each has."
  )

  @OptionGroup var options: LibraryOptions

  @Argument(help: "Search terms: field:value, or text.")
  var query: [String] = []

  func run() throws {
    let library = try options.open()
    let issues = try library.search(Longbox.SearchQuery(arguments: query), in: options.index(of: library))
    for summary in Longbox.PublisherSummary.summaries(of: issues) {
      print(IssueLine.publisher(summary))
    }
  }
}
