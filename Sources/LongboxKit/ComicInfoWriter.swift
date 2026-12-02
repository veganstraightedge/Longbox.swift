//
// ComicInfoWriter.swift
// LongboxKit
//

import ComicBook
import ComicInfo
import Foundation

extension Longbox {
  /// Writes changes into the `ComicInfo.xml` inside a comic file.
  public enum ComicInfoWriter {
    /// `ComicInfo.xml` element names, and the keys ComicInfo.swift encodes them under.
    static let codingKeys: [String: String] = [
      "AgeRating": "ageRating", "AlternateCount": "alternateCount", "AlternateNumber": "alternateNumber",
      "AlternateSeries": "alternateSeries", "BlackAndWhite": "blackAndWhite", "Characters": "charactersRawData",
      "Colorist": "colorist", "CommunityRating": "communityRating", "Count": "count", "CoverArtist": "coverArtist",
      "Day": "day", "Editor": "editor", "Format": "format", "Genre": "genreRawData", "Imprint": "imprint",
      "Inker": "inker", "LanguageISO": "languageISO", "Letterer": "letterer", "Locations": "locationsRawData",
      "MainCharacterOrTeam": "mainCharacterOrTeam", "Manga": "manga", "Month": "month", "Notes": "notes",
      "Number": "number", "PageCount": "pageCount", "Penciller": "penciller", "Publisher": "publisher",
      "Review": "review", "ScanInformation": "scanInformation", "Series": "series", "SeriesGroup": "seriesGroup",
      "StoryArc": "storyArc", "StoryArcNumber": "storyArcNumber", "Summary": "summary", "Teams": "teamsRawData",
      "Title": "title", "Translator": "translator", "Volume": "volume", "Web": "webRawData", "Writer": "writer",
      "Year": "year",
    ]

    /// The elements whose values are whole numbers.
    static let integerElements: Set<String> = [
      "AlternateCount", "Count", "Day", "Month", "PageCount", "Volume", "Year",
    ]

    /// `issue` with `changes` made: element names and new values, where an empty value clears one.
    ///
    /// - Throws: ``LongboxError/unknownElement(_:)`` for an element ComicInfo doesn't have.
    public static func applying(_ changes: [String: String], to issue: ComicInfo.Issue) throws -> ComicInfo.Issue {
      let data = try JSONEncoder().encode(issue)
      var fields = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
      for (element, value) in changes {
        guard let key = codingKeys[element] else { throw LongboxError.unknownElement(element) }
        if value.isEmpty {
          fields[key] = nil
        } else if integerElements.contains(element) {
          guard let number = Int(value) else { throw LongboxError.invalidValue(element, value) }
          fields[key] = number
        } else {
          fields[key] = value
        }
      }
      let changed = try JSONSerialization.data(withJSONObject: fields)
      return try JSONDecoder().decode(ComicInfo.Issue.self, from: changed)
    }

    /// Writes `changes` into the `ComicInfo.xml` of the comic `file`, and returns the file written.
    ///
    /// A `.cbz`, `.cb7` or `.cbt` is rewritten in place. Any other format can't be written, so it's
    /// converted: a `.cbz` with the same name is written beside it, and the original goes to
    /// `originals`.
    public static func write(_ changes: [String: String], to file: URL, originals: OriginalsDisposal) throws -> URL {
      let comic = try ComicBook(path: file.path)
      let issue = try applying(changes, to: try comic.info() ?? ComicInfo.Issue())

      let workFolder = FileManager.default.temporaryDirectory.appending(path: "longbox-\(UUID().uuidString)")
      defer { try? FileManager.default.removeItem(at: workFolder) }
      let pages = workFolder.appending(path: "comic.cb")
      try comic.extract(options: ComicBook.ExtractOptions(to: pages.path))
      try issue.save(to: pages.appending(path: "ComicInfo.xml"))

      let fileExtension = file.pathExtension.lowercased()
      let isWritable = IssueDetails.writableExtensions.contains(fileExtension)
      let destination = isWritable ? file : file.deletingPathExtension().appendingPathExtension("cbz")
      guard isWritable || !FileManager.default.fileExists(atPath: destination.path) else {
        throw LongboxError.destinationExists(destination.path)
      }

      let sidecar = file.deletingLastPathComponent()
        .appending(path: ".longbox-write-\(UUID().uuidString).\(destination.pathExtension)")
      try ComicBook.archive(pages.path, options: ComicBook.ArchiveOptions(to: sidecar.path, contents: .all))

      if isWritable {
        _ = try FileManager.default.replaceItemAt(destination, withItemAt: sidecar)
      } else {
        try originals.dispose(of: file)
        try FileManager.default.moveItem(at: sidecar, to: destination)
      }
      return destination
    }
  }
}
