//
// SourcesDownloadCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

struct SourcesDownloadCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "download", abstract: "Download items from a source into Inbox/, then organize.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The source's name.")
  var name: String

  @Argument(help: "Item ids, as `sources search` lists them.")
  var items: [String]

  func run() async throws {
    let library = try options.open()
    let index = try options.index(of: library)
    for result in try await library.download(itemIDs: items, from: name, index: index) {
      switch result.outcome {
      case .imported: print("Imported \(result.path ?? "")")
      case .destinationExists: print("Skipped \(result.source.lastPathComponent): \(result.path ?? "") is taken")
      case .notAComic: print("Skipped \(result.source.lastPathComponent): not a comic")
      case .failed(let reason): print("Failed \(result.source.lastPathComponent): \(reason)")
      }
    }
    if library.configuration.organize {
      OrganizeOutput.print(try library.organize(index: index, dryRun: false), in: library, dryRun: false)
    }
  }
}
