//
// LongboxCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

@main
struct LongboxCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "longbox",
    abstract: "Manage a library of comic books: organize, search, read lists, sync.",
    version: Longbox.version,
    subcommands: [VersionCommand.self]
  )
}
