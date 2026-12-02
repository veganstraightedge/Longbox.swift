//
// IssuesCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct IssuesCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "issues",
    abstract: "List the library's issues, or those a search finds."
  )

  @OptionGroup var options: LibraryOptions

  @Argument(help: "Search terms: field:value, or text.")
  var query: [String] = []

  func run() throws {
    let library = try options.open()
    let issues = try library.search(Longbox.SearchQuery(arguments: query), in: options.index(of: library))
    for issue in issues {
      print(IssueLine.path(of: issue, in: library))
    }
  }
}
