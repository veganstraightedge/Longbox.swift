//
// SourcesCommand.swift
// LongboxCLI
//

import ArgumentParser

struct SourcesCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "sources",
    abstract: "Get comic book files from sources registered in _longbox/sources.yml.",
    subcommands: [
      SourcesListCommand.self, SourcesAddCommand.self, SourcesSearchCommand.self, SourcesDownloadCommand.self,
    ],
    defaultSubcommand: SourcesListCommand.self
  )
}
