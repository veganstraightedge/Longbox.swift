//
// ScanCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct ScanCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "scan",
    abstract: "Build or refresh the library's index, and its cover thumbnails."
  )

  @OptionGroup var options: LibraryOptions

  @Flag(help: "Don't make cover thumbnails.")
  var noCovers = false

  func run() throws {
    let library = try options.open()
    let report = try library.scan(into: options.index(of: library), covers: !noCovers)
    print(
      "Added \(report.added), updated \(report.updated), removed \(report.removed), unchanged \(report.unchanged), "
        + "covers \(report.covers) made, \(report.coversRemoved) removed."
    )
    for root in report.unreachableRoots {
      print("Skipped content root \(root): not reachable.")
    }
  }
}
