//
// ComicRackImport.swift
// LongboxKit
//

extension Longbox {
  /// The List a ComicRack reading list made, and the books it couldn't find in the index.
  public struct ComicRackImport: Equatable, Sendable {
    public var list: ReadingList
    public var unresolved: [ComicRackBook]

    public init(list: ReadingList, unresolved: [ComicRackBook]) {
      self.list = list
      self.unresolved = unresolved
    }
  }
}
