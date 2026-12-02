//
// SourcesAddCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct SourcesAddCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "add", abstract: "Register a folder of comics (--folder PATH) or an OPDS catalog (--opds URL).")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The source's name.")
  var name: String

  @Option(help: "A folder of comic files.", completion: .directory)
  var folder: String?

  @Option(help: "An OPDS catalog's URL.")
  var opds: String?

  func run() throws {
    let library = try options.open()
    if let folder {
      let root = URL(filePath: (folder as NSString).expandingTildeInPath).standardizedFileURL.path
      try library.addSource(.folder(name: name, root: root))
    } else if let opds {
      try library.addSource(.opds(name: name, url: opds))
    } else {
      throw ValidationError("Usage: longbox sources add NAME --folder PATH or --opds URL")
    }
  }
}
