//
// SearchField.swift
// LongboxKit
//

extension Longbox {
  /// A field a search term can name, as in `publisher:Image`.
  public enum SearchField: String, CaseIterable, Equatable, Hashable, Sendable {
    case arc
    /// The penciller, inker, colorist or cover artist.
    case artist
    case character
    case format
    case genre
    case imprint
    /// `missing:metadata`: issues with no `ComicInfo.xml`.
    case missing
    case number
    case path
    case publisher
    /// `read:yes` or `read:no`, from reading progress.
    case read
    case series
    case tag
    case team
    case title
    case volume
    case writer
    case year
  }
}
