//
// SourcesBrowseCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SourcesBrowseCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "browse",
    abstract: "List a page of a source's groups, then items, each with its id and title, then the next page's cursor."
  )

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The source's name.")
  var name: String

  @Argument(help: "A group's id, as browsing lists it (default: the top level).")
  var group: String?

  @Option(help: "Where the page starts: a \"next\" cursor from before.")
  var cursor: String?

  func run() async throws {
    let listing = try await options.open().browse(
      sourceNamed: name, groupID: group, cursor: cursor, credentials: try Longbox.Credentials.load())
    listing.groups.forEach { print("group  \($0.id)  \($0.title)") }
    listing.items.forEach { print("item  \($0.id)  \($0.title)") }
    if let next = listing.nextCursor { print("next  \(next)") }
  }
}
