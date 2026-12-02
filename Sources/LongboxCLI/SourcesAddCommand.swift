//
// SourcesAddCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct SourcesAddCommand: ParsableCommand {
  static let configuration = CommandConfiguration(commandName: "add", abstract: "Register a folder of comics as a source.")

  @OptionGroup var options: LibraryOptions

  @Argument(help: "The source's name.")
  var name: String

  @Argument(help: "The folder.", completion: .directory)
  var folder: String

  func run() throws {
    let root = URL(filePath: (folder as NSString).expandingTildeInPath).standardizedFileURL.path
    try options.open().addSource(Longbox.SourceRegistration(name: name, kind: .folder, root: root))
  }
}
