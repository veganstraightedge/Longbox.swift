//
// CleanCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct CleanCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "clean",
    abstract: "Clean the names of the comics in Inbox/, with the tags, exceptions and publishers in _longbox.yml."
  )

  @OptionGroup var options: LibraryOptions

  @Flag(help: "Say what would be renamed, without renaming anything.")
  var dryRun = false

  func run() throws {
    let library = try options.open()
    let renames = try library.clean(index: options.index(of: library), dryRun: dryRun)
    for rename in renames {
      switch rename.outcome {
      case .rename: print("\(dryRun ? "Would rename" : "Renamed") \(rename.path) → \(rename.newPath)")
      case .duplicate: print("Duplicate: \(rename.path) → \(rename.newPath)")
      case .destinationExists: print("Skipped \(rename.path): \(rename.newPath) is taken")
      }
    }
    if renames.isEmpty { print("Every name is clean.") }
  }
}
