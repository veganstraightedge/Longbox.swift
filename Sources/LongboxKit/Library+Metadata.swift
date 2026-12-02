//
// Library+Metadata.swift
// LongboxKit
//

import ComicBook
import ComicInfo
import Foundation

extension Longbox.Library {
  /// The `ComicInfo.xml` of `issue`: read from its file when its content root is reachable, or else
  /// made from its indexed details.
  public func comicInfo(of issue: Longbox.IssueDetails) throws -> ComicInfo.Issue {
    if isReachable(try contentRoot(id: issue.root)), let info = try? ComicBook(path: url(of: issue).path).info() {
      return info
    }
    return ComicInfo.Issue(
      ageRating: issue.ageRating.flatMap(ComicInfo.AgeRating.init(rawValue:)), charactersRawData: issue.characters,
      colorist: issue.colorist, coverArtist: issue.coverArtist, editor: issue.editor, genreRawData: issue.genre,
      imprint: issue.imprint, inker: issue.inker, letterer: issue.letterer,
      manga: issue.manga.flatMap(ComicInfo.Manga.init(rawValue:)), month: issue.month, number: issue.number,
      pageCount: issue.pageCount, penciller: issue.penciller, publisher: issue.publisher, series: issue.series,
      storyArc: issue.storyArc, summary: issue.summary, teamsRawData: issue.teams, title: issue.title,
      volume: issue.volume, webRawData: issue.web, writer: issue.writer, year: issue.year)
  }

  /// Fills the blanks of `issue` from the kept details of match `matchID`, as a pending edit that
  /// shows in `index` straight away.
  ///
  /// - Returns: The changes queued, by element name.
  @discardableResult
  nonisolated(nonsending) public func applyMetadata(
    matchID: String, to issue: Longbox.IssueDetails, lookup: Longbox.MetadataLookup, index: Longbox.Index
  ) async throws -> [String: String] {
    let found = try await lookup.issue(matchID: matchID, for: Longbox.MetadataLookup.query(for: issue))
    let changes = try Longbox.MetadataLookup.changes(fillingBlanksOf: comicInfo(of: issue), with: found)
    if !changes.isEmpty { try queueEdit(of: issue, changes: changes, index: index) }
    return changes
  }
}
