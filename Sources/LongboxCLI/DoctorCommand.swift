//
// DoctorCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct DoctorCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "doctor",
    abstract: "Find duplicates, missing ComicInfo.xml, unreadable archives and files that aren't .cbz."
  )

  @OptionGroup var options: LibraryOptions

  func run() throws {
    let library = try options.open()
    let report = try library.doctor(index: options.index(of: library))
    let path = { (issue: Longbox.IssueDetails) in IssueLine.path(of: issue, in: library) }

    print("Duplicates: \(report.duplicates.count)")
    for group in report.duplicates {
      group.forEach { print("  \(path($0))") }
      print("")
    }
    print("Missing metadata: \(report.missingMetadata.count)")
    report.missingMetadata.forEach { print("  \(path($0))") }
    print("Unreadable: \(report.unreadable.count)")
    report.unreadable.forEach { print("  \(path($0))") }
    print("Not .cbz: \(report.notCBZ.count)")
    report.notCBZ.forEach { print("  \(path($0))") }
    for root in report.unreachableRoots {
      print("Content root \(root) is offline: its archives weren't opened.")
    }
  }
}
