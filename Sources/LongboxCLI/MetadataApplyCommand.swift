//
// MetadataApplyCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct MetadataApplyCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "apply",
    abstract: "Fill the blanks in issues' ComicInfo.xml from a match (the best one, unless --match)."
  )

  @OptionGroup var options: LibraryOptions
  @OptionGroup var metadata: MetadataOptions

  func run() async throws {
    let library = try options.open()
    let index = try options.index(of: library)
    let lookup = try metadata.lookup()
    for file in metadata.urls {
      let issue = try library.issue(atFile: file, index: index)
      let query = Longbox.MetadataLookup.query(for: issue)
      for problem in await lookup.fetch(for: query) {
        print("! \(problem)")
      }
      let bestMatch = try await lookup.matches(for: query).first?.id
      guard let matchID = metadata.match ?? bestMatch else {
        print("No match for \(IssueLine.path(of: issue, in: library))")
        continue
      }
      let changes = try await library.applyMetadata(matchID: matchID, to: issue, lookup: lookup, index: index)
      let list = changes.keys.sorted().joined(separator: ", ")
      print("\(IssueLine.path(of: issue, in: library)): \(changes.isEmpty ? "nothing to fill" : "filling \(list)")")
    }
    let report = try library.applyPendingChanges(index: index)
    print("Written \(report.applied.count), queued \(report.waiting.count), conflicts \(report.conflicts.count).")
  }
}
