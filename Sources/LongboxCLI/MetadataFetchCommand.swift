//
// MetadataFetchCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct MetadataFetchCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "fetch",
    abstract: "Fetch details for issues into the cache, and list their matches."
  )

  @OptionGroup var options: LibraryOptions
  @OptionGroup var metadata: MetadataOptions

  @Option(help: "How many of each database's best matches to fetch details for.")
  var limit = 1

  func run() async throws {
    let library = try options.open()
    let index = try options.index(of: library)
    let lookup = try metadata.lookup()
    for file in metadata.urls {
      let issue = try library.issue(atFile: file, index: index)
      let query = Longbox.MetadataLookup.query(for: issue)
      print(IssueLine.path(of: issue, in: library))
      for problem in await lookup.fetch(for: query, limit: limit) {
        print("  ! \(problem)")
      }
      for match in try await lookup.matches(for: query) where metadata.match == nil || match.id == metadata.match {
        print("  \(match.id)  \(match.heading)\(match.details.map { " — \($0)" } ?? "")")
      }
    }
  }
}
