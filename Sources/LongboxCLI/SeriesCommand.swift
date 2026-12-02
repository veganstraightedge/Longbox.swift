//
// SeriesCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SeriesCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "series",
    abstract: "List the library's series, with how many issues each has."
  )

  @OptionGroup var options: LibraryOptions

  @Argument(help: "Search terms: field:value, or text.")
  var query: [String] = []

  func run() throws {
    let library = try options.open()
    let issues = try library.search(Longbox.SearchQuery(arguments: query), in: options.index(of: library))
    for summary in Longbox.SeriesSummary.summaries(of: issues) {
      print(IssueLine.series(summary))
    }
  }
}
