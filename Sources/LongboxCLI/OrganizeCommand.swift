//
// OrganizeCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct OrganizeCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "organize",
    abstract: "Rename and move comics into Publishers/<Publisher>/<Series>/."
  )

  @OptionGroup var options: LibraryOptions

  @Flag(help: "Say what would move, without moving anything.")
  var dryRun = false

  func run() throws {
    let library = try options.open()
    let moves = try library.organize(index: options.index(of: library), dryRun: dryRun)
    OrganizeOutput.print(moves, in: library, dryRun: dryRun)
  }
}
