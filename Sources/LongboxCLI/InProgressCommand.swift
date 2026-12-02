//
// InProgressCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct InProgressCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "in-progress",
    abstract: "List the issues being read: past page 1, not read, most recently read first."
  )

  @OptionGroup var options: LibraryOptions

  func run() throws {
    let library = try options.open()
    for issue in try library.inProgressIssues(in: options.index(of: library)) {
      print(IssueLine.path(of: issue, in: library))
    }
  }
}
