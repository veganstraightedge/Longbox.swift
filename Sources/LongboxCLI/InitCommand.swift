//
// InitCommand.swift
// LongboxCLI
//

import ArgumentParser
import Foundation
import LongboxKit

struct InitCommand: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "init",
    abstract: "Make a library folder: _longbox.yml, Inbox/ and Publishers/."
  )

  @Argument(help: "The folder (default: the current folder).", completion: .directory)
  var path: String?

  func run() throws {
    let folder = URL(filePath: ((path ?? FileManager.default.currentDirectoryPath) as NSString).expandingTildeInPath)
    let library = try Longbox.Library.create(at: folder)
    print("Made library \(library.name) in \(library.metadataRoot.path)")
  }
}
