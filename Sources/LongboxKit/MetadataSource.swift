//
// MetadataSource.swift
// LongboxKit
//

extension Longbox {
  /// Where an issue's details came from.
  public enum MetadataSource: String, Equatable, Hashable, Sendable {
    /// The `ComicInfo.xml` inside the comic.
    case comicInfo = "comicinfo"
    /// The comic's file and folder names.
    case filename
  }
}
