//
// Configuration+FilenameCleaner.swift
// LongboxKit
//

import ComicInfo

extension Longbox.Configuration {
  /// The library's rules for cleaning file names: its tags, exceptions, publishers and aliases.
  public var filenameCleaner: ComicInfo.FilenameCleaner {
    ComicInfo.FilenameCleaner(
      tags: tags, exceptions: exceptions, publishers: publishers, publisherAliases: publisherAliases)
  }
}
