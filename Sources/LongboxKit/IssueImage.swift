//
// IssueImage.swift
// LongboxKit
//

import Foundation

extension Longbox {
  /// An image of an issue, such as its cover or a page, with its media type.
  public struct IssueImage: Equatable, Sendable {
    public var data: Data
    /// The media type, such as `image/jpeg`.
    public var contentType: String

    public init(data: Data, contentType: String) {
      self.data = data
      self.contentType = contentType
    }
  }
}
