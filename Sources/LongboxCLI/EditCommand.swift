//
// EditCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct EditCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "edit",
    abstract: "Change ComicInfo.xml details of comic files.",
    discussion: """
      longbox edit FILE… --set Series=Saga --set Number=1 --set Summary=

      The edits show in the index at once. They're written into the files now if their content
      root is reachable, and otherwise queued until it is (see `longbox pending`). An empty value
      clears an element.
      """
  )

  @OptionGroup var options: LibraryOptions

  @Argument(help: "Comic files in the library.", completion: .file())
  var files: [String]

  @Option(name: .customLong("set"), help: "Element=Value, as named in ComicInfo.xml.")
  var assignments: [String]

  func run() throws {
    var changes: [String: String] = [:]
    for assignment in assignments {
      guard let equals = assignment.firstIndex(of: "=") else {
        throw ValidationError("Use --set Element=Value, not \(assignment)")
      }
      changes[String(assignment[..<equals])] = String(assignment[assignment.index(after: equals)...])
    }
    guard !changes.isEmpty else { throw ValidationError("Nothing to change: use --set Element=Value") }

    let library = try options.open()
    let index = try options.index(of: library)
    for file in files {
      let issue = try library.issue(atFile: URL(filePath: (file as NSString).expandingTildeInPath), index: index)
      try library.queueEdit(of: issue, changes: changes, index: index)
    }
    let report = try library.applyPendingChanges(index: index)
    print("Written \(report.applied.count), queued \(report.waiting.count), conflicts \(report.conflicts.count).")
  }
}
