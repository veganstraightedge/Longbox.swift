//
// PendingCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct PendingCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "pending",
    abstract: "List the edits and moves queued while a content root was offline.",
    subcommands: [PendingApplyCommand.self]
  )

  @OptionGroup var options: LibraryOptions

  func run() throws {
    let changes = try options.open().pendingChanges()
    for change in changes {
      let issue = "\(change.reference.root ?? "?"):\(change.reference.path ?? "?")"
      switch change.kind {
      case .edit:
        let edits = change.changes.keys.sorted().map { "\($0)=\(change.changes[$0] ?? "")" }
        print("\(change.id) edit \(issue) \(edits.joined(separator: " "))")
      case .move:
        print("\(change.id) move \(issue) → \(change.destination?.root ?? "?"):\(change.destination?.path ?? "?")")
      }
    }
    if changes.isEmpty { print("Nothing pending.") }
  }
}
