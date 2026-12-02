//
// MetadataCommand.swift
// LongboxCLI
//

import ArgumentParser

struct MetadataCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "metadata",
    abstract: "Look issues up in Metron, Comic Vine and the Grand Comics Database, through the shared cache.",
    discussion: """
      Keys come from METRON_TOKEN and COMIC_VINE_API_KEY, or ~/.config/longbox/credentials.yml
      (metron_token, comic_vine_api_key; mode 600). What the databases answer is kept in
      ComicInfoLocal's cache (~/.local/share/comicinfo-local), so --offline works from it alone.
      """,
    subcommands: [MetadataFetchCommand.self, MetadataApplyCommand.self]
  )
}
