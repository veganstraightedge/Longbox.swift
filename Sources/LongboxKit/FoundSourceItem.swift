//
// FoundSourceItem.swift
// LongboxKit
//

import ComicBookSource

extension Longbox {
  /// An item a search of the library's sources found, and the source it's in.
  public struct FoundSourceItem: Equatable, Sendable {
    /// The source's name.
    public var source: String
    public var item: ComicBookSource.Item

    public init(source: String, item: ComicBookSource.Item) {
      self.source = source
      self.item = item
    }
  }
}
