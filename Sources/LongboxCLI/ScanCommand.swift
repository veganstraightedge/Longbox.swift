//
// ScanCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct ScanCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "scan",
    abstract: "Build or refresh the library's index."
  )

  @OptionGroup var options: LibraryOptions

  func run() throws {
    let library = try options.open()
    let report = try library.scan(into: options.index(of: library))
    print(
      "Added \(report.added), updated \(report.updated), removed \(report.removed), unchanged \(report.unchanged)."
    )
    for root in report.unreachableRoots {
      print("Skipped content root \(root): not reachable.")
    }
  }
}
