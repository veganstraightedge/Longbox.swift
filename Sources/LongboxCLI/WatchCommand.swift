//
// WatchCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct WatchCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "watch",
    abstract: "Import comics that land in a folder, such as an *arr app's completed downloads, once they settle."
  )

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The folder to watch.", completion: .directory)
  var folder: String

  @Flag(help: "Move the files instead of copying them.")
  var move = false

  @Option(help: "Seconds between looks.")
  var interval = Longbox.WatchFolder.defaultInterval

  @Option(help: .hidden)
  var polls: Int?

  func run() async throws {
    let library = try options.open()
    let index = try options.index(of: library)
    let url = URL(filePath: (folder as NSString).expandingTildeInPath).standardizedFileURL
    var watch = Longbox.WatchFolder(library: library, folder: url, move: move)

    print("Watching \(url.path) every \(interval) seconds (Ctrl-C to stop)")
    try await watch.run(index: index, interval: interval, polls: polls) { results in
      for result in results {
        let note =
          switch result.outcome {
          case .imported: ""
          case .destinationExists: " (taken)"
          case .notAComic: " (not a comic)"
          case .failed(let reason): " (\(reason))"
          }
        print("\(result.source.lastPathComponent) → \(result.path ?? "-")\(note)")
      }
    }
  }
}
