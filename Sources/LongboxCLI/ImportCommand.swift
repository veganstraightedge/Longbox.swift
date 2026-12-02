//
// ImportCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct ImportCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "import",
    abstract: "Copy or move comic files into Inbox/, converting to .cbz if needed, then organize."
  )

  @OptionGroup var options: LibraryOptions

  @Argument(help: "Comic files.", completion: .file())
  var files: [String]

  @Flag(help: "Move the files instead of copying them.")
  var move = false

  func run() throws {
    let library = try options.open()
    let index = try options.index(of: library)
    let urls = files.map { URL(filePath: ($0 as NSString).expandingTildeInPath) }
    for result in try library.importFiles(urls, move: move, index: index) {
      switch result.outcome {
      case .imported: print("Imported \(result.path ?? result.source.path)")
      case .destinationExists: print("Skipped \(result.source.path): \(result.path ?? "") is taken")
      case .notAComic: print("Skipped \(result.source.path): not a comic")
      case .failed(let reason): print("Failed \(result.source.path): \(reason)")
      }
    }
    if library.configuration.organize {
      OrganizeOutput.print(try library.organize(index: index, dryRun: false), in: library, dryRun: false)
    }
  }
}
