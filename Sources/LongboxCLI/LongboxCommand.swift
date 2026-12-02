//
// LongboxCommand.swift
// LongboxCLI
//

import ArgumentParser
import LongboxKit

@main
struct LongboxCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "longbox",
    abstract: "Manage a library of comic books: organize, search, read lists, sync.",
    version: Longbox.version,
    subcommands: [
      InitCommand.self, ScanCommand.self, SearchCommand.self, PublishersCommand.self, SeriesCommand.self,
      IssuesCommand.self, ListsCommand.self, SmartListsCommand.self, FavoritesCommand.self, EditCommand.self,
      MetadataCommand.self, SourcesCommand.self, ServeCommand.self, OrganizeCommand.self, ImportCommand.self,
      WatchCommand.self, InProgressCommand.self,
      CleanCommand.self,
      DoctorCommand.self, PendingCommand.self, SyncCommand.self, ConfigCommand.self, VersionCommand.self,
    ]
  )
}
