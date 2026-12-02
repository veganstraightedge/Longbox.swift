//
// PendingApplyCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct PendingApplyCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "apply",
    abstract: "Apply the pending edits and moves whose content roots are reachable, then organize."
  )

  @OptionGroup var options: LibraryOptions

  func run() throws {
    let library = try options.open()
    let index = try options.index(of: library)
    let report = try library.applyPendingChanges(index: index)
    print("Applied \(report.applied.count), waiting \(report.waiting.count), conflicts \(report.conflicts.count).")
    for conflict in report.conflicts {
      let issue = "\(conflict.change.reference.root ?? "?"):\(conflict.change.reference.path ?? "?")"
      print("Conflict (\(conflict.change.kind.rawValue)) \(issue): \(Self.describe(conflict.problem))")
    }
    if library.configuration.organize, !report.applied.isEmpty {
      OrganizeOutput.print(try library.organize(index: index, dryRun: false), in: library, dryRun: false)
    }
  }

  private static func describe(_ problem: Longbox.PendingProblem) -> String {
    switch problem {
    case .missing: "the issue can't be found"
    case .changedSinceQueued: "the file changed since this was queued"
    case .destinationExists: "the destination is taken"
    case .failed(let reason): reason
    }
  }
}
