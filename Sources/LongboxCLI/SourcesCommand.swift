//
// SourcesCommand.swift
// LongboxCLI
//

import ArgumentParser

struct SourcesCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "sources",
    abstract: "Comic sources in _longbox/sources.yml (OPDS logins go in ~/.config/longbox/credentials.yml).",
    subcommands: [
      SourcesListCommand.self, SourcesAddCommand.self, SourcesRemoveCommand.self, SourcesBrowseCommand.self,
      SourcesSearchCommand.self, SourcesDownloadCommand.self,
    ],
    defaultSubcommand: SourcesListCommand.self
  )
}
