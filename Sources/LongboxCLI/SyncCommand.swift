//
// SyncCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct SyncCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "sync",
    abstract: "Back the whole library up to another folder, adding and updating only."
  )

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The backup folder.", completion: .directory)
  var destination: String

  func run() throws {
    var library = try options.open()
    let report = try library.sync(to: URL(filePath: (destination as NSString).expandingTildeInPath))
    print("Copied \(report.copied), unchanged \(report.unchanged).")
    for root in report.unreachableRoots {
      print("Skipped content root \(root): not reachable.")
    }
  }
}
