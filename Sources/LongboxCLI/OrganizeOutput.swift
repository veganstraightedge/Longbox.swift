//
// OrganizeOutput.swift
// LongboxCLI
//

import LongboxKit

/// How the commands print what organizing did.
enum OrganizeOutput {
  static func print(_ moves: [Longbox.OrganizerMove], in library: Longbox.Library, dryRun: Bool) {
    for move in moves {
      let destination = "\(move.destination.root ?? "?"):\(move.destination.path ?? "?")"
      let source = "\(move.issue.root):\(move.issue.path)"
      switch move.outcome {
      case .move: Swift.print("\(dryRun ? "Would move" : "Moved") \(source) → \(destination)")
      case .queue: Swift.print("\(dryRun ? "Would queue" : "Queued") \(source) → \(destination) (root offline)")
      case .destinationExists: Swift.print("Skipped \(source): \(destination) is taken")
      case .sourceUnreachable: Swift.print("Skipped \(source): its content root is offline")
      }
    }
    if moves.isEmpty { Swift.print("Everything is in its place.") }
  }
}
