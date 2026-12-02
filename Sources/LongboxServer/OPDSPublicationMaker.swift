//
// OPDSPublicationMaker.swift
// LongboxServer
//

import Foundation
import LongboxKit
import OPDS

/// Makes an indexed issue into an OPDS publication.
///
/// Its file (an acquisition link) and pages (a Page Streaming link, with the page count and the
/// last page read from progress) are linked only while its file can be reached. Its cover is
/// linked while the file can be reached or a cover was saved.
struct OPDSPublicationMaker {
  let library: Longbox.Library
  let index: Longbox.Index

  /// The URL path of an issue's resource, addressed by fingerprint, so it lasts through rebuilding the index.
  static func href(_ issue: Longbox.IssueDetails, _ path: String) -> String {
    "\(OPDSCatalog.issuesPrefix)/\(issue.fingerprint)\(path)"
  }

  func publication(for issue: Longbox.IssueDetails) -> OPDS.Publication {
    let images = Longbox.IssueImages(library: library, issue: issue, index: index)
    let isReachable = images.isReachable
    let pageCount = issue.pageCount ?? images.pageCount()

    return OPDS.Publication(
      identifier: "urn:longbox:\(issue.fingerprint)",
      title: Self.title(of: issue),
      authors: Self.names(issue.writer).map { OPDS.Contributor(name: $0) },
      publisher: issue.publisher,
      published: issue.year.map(String.init),
      updated: Date(timeIntervalSince1970: issue.modified),
      summary: issue.summary,
      numberOfPages: pageCount,
      series: issue.series.map { [OPDS.Series(name: $0, position: issue.number.flatMap(Double.init))] } ?? [],
      links: isReachable ? links(for: issue, pageCount: pageCount) : [],
      images: images.hasCover ? coverLinks(for: issue) : []
    )
  }

  /// "Series #Number: Title", or the file name when there's no series.
  static func title(of issue: Longbox.IssueDetails) -> String {
    guard let series = issue.series else { return (issue.filename as NSString).deletingPathExtension }
    let numbered = issue.number.map { "\(series) #\($0)" } ?? series
    return issue.title.map { "\(numbered): \($0)" } ?? numbered
  }

  private static func names(_ text: String?) -> [String] {
    (text ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
  }

  private func coverLinks(for issue: Longbox.IssueDetails) -> [OPDS.Link] {
    let href = Self.href(issue, "/cover")
    return [
      OPDS.Link(href: href, rels: [OPDS.Relation.image], type: Longbox.IssueImages.jpeg),
      OPDS.Link(href: href, rels: [OPDS.Relation.thumbnail], type: Longbox.IssueImages.jpeg),
    ]
  }

  private func links(for issue: Longbox.IssueDetails, pageCount: Int?) -> [OPDS.Link] {
    var links = [
      OPDS.Link(
        // Ends in the file name, so a client names its download after it.
        href: Self.href(issue, "/file/\(URLText.pathEscaped(issue.filename))"), rels: [OPDS.Relation.openAccess],
        type: OPDSMediaTypes.type(forExtension: (issue.path as NSString).pathExtension), title: issue.filename)
    ]
    if let pageCount, pageCount > 0 {
      let entry = try? library.progress(for: issue)
      links.append(
        OPDS.Link(
          href: Self.href(issue, "/pages/{pageNumber}?width={maxWidth}"), rels: [OPDS.Relation.pageStream],
          type: Longbox.IssueImages.jpeg, templated: true,
          pageStream: OPDS.PageStream(count: pageCount, lastRead: entry?.page, lastReadDate: entry?.updated)))
    }
    return links
  }
}
