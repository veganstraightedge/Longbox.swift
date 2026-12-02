//
// IssueImages.swift
// LongboxKit
//

import ComicBook
import Foundation
import ImageIO
import UniformTypeIdentifiers

extension Longbox {
  /// An issue's cover and pages, for serving and reading.
  ///
  /// The cover is the one saved beside the index when there is one, so it works with the drive
  /// unplugged, or else its cover thumbnail. Pages are read one at a time, without extracting the
  /// archive, always as JPEG, and can be scaled down to a maximum width.
  public struct IssueImages {
    /// The media type of every cover and page.
    public static let jpeg = "image/jpeg"

    /// How good a re-encoded page is, from 0 to 1.
    static let jpegQuality = 0.85

    public let library: Library
    public let issue: IssueDetails
    public let index: Index

    public init(library: Library, issue: IssueDetails, index: Index) {
      self.library = library
      self.issue = issue
      self.index = index
    }

    /// Whether the issue's file can be read now.
    public var isReachable: Bool {
      guard let root = try? library.contentRoot(id: issue.root), library.isReachable(root),
        let file = try? library.url(of: issue)
      else { return false }
      return FileManager.default.fileExists(atPath: file.path)
    }

    /// The cover as a JPEG: the saved one, or else made from the file, or nil when neither can be had.
    public func cover() throws -> IssueImage? {
      let saved = index.coverURL(fingerprint: issue.fingerprint)
      if FileManager.default.fileExists(atPath: saved.path) {
        return IssueImage(data: try Data(contentsOf: saved), contentType: Self.jpeg)
      }
      guard isReachable, let thumbnail = try? comicBook().coverThumbnail() else { return nil }
      return IssueImage(data: thumbnail, contentType: Self.jpeg)
    }

    /// Whether there's a cover to serve: a saved one, or a reachable file.
    public var hasCover: Bool {
      FileManager.default.fileExists(atPath: index.coverURL(fingerprint: issue.fingerprint).path) || isReachable
    }

    /// How many pages the file has, or nil when it can't be reached or read.
    public func pageCount() -> Int? {
      guard isReachable else { return nil }
      return try? comicBook().pageCount()
    }

    /// Page `number`, counting from 0, as a JPEG, scaled down to `maxWidth` when it's wider.
    ///
    /// A JPEG page that needs no scaling is sent as it's stored.
    ///
    /// - Throws: ``LongboxError/unreachableContentRoot(_:)`` when the file can't be reached, and
    ///   ``LongboxError/noSuchPage(_:)`` for a page it doesn't have.
    public func page(_ number: Int, maxWidth: Int? = nil) throws -> IssueImage {
      guard isReachable else { throw LongboxError.unreachableContentRoot(issue.root) }
      let comic = try comicBook()
      let pages = try comic.pages()
      guard pages.indices.contains(number) else { throw LongboxError.noSuchPage(number) }
      let page = pages[number]
      return try Self.jpeg(try comic.pageData(page), name: page.name, maxWidth: maxWidth)
    }

    // MARK: - Private

    private func comicBook() throws -> ComicBook {
      try ComicBook(path: library.url(of: issue).path)
    }

    private static func jpeg(_ data: Data, name: String, maxWidth: Int?) throws -> IssueImage {
      guard let source = CGImageSourceCreateWithData(data as CFData, nil),
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
        let width = properties[kCGImagePropertyPixelWidth] as? Int,
        let height = properties[kCGImagePropertyPixelHeight] as? Int, width > 0
      else { throw LongboxError.unreadableImage(name) }

      let scales = maxWidth.map { $0 > 0 && width > $0 } ?? false
      let isJPEG = ["jpg", "jpeg"].contains((name as NSString).pathExtension.lowercased())
      if !scales, isJPEG { return IssueImage(data: data, contentType: Self.jpeg) }

      let image: CGImage?
      if scales, let maxWidth {
        let longestSide = height > width ? (maxWidth * height + width - 1) / width : maxWidth
        let options: [CFString: Any] = [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: longestSide,
        ]
        image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
      } else {
        image = CGImageSourceCreateImageAtIndex(source, 0, nil)
      }
      guard let image else { throw LongboxError.unreadableImage(name) }

      let output = NSMutableData()
      guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil)
      else { throw LongboxError.unreadableImage(name) }
      CGImageDestinationAddImage(
        destination, image, [kCGImageDestinationLossyCompressionQuality: jpegQuality] as CFDictionary)
      guard CGImageDestinationFinalize(destination) else { throw LongboxError.unreadableImage(name) }
      return IssueImage(data: output as Data, contentType: Self.jpeg)
    }
  }
}
