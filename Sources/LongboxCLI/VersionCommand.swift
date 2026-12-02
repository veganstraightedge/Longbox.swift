//
// VersionCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct VersionCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "version",
    abstract: "Print Longbox's version."
  )

  func run() {
    print(Longbox.version)
  }
}
