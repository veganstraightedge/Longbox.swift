//
// ItemDownloadProgress.swift
// LongboxKit
//

import ComicBookSource

extension Longbox {
  /// How far the download of one item from a source has got.
  public struct ItemDownloadProgress: Equatable, Sendable {
    /// The item's id.
    public var itemID: String
    public var progress: ComicBookSource.DownloadProgress

    public init(itemID: String, progress: ComicBookSource.DownloadProgress) {
      self.itemID = itemID
      self.progress = progress
    }
  }
}
