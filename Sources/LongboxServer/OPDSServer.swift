//
// OPDSServer.swift
// LongboxServer
//

import Foundation
import LongboxKit
import OPDS

/// Serves a library as an OPDS catalog, answering one request at a time.
///
/// ```
/// /opds                       OPDS 1.2 (Atom)        /opds/v2 …  the same in OPDS 2.0 (JSON)
/// /opds/publishers            /opds/publishers/<name>
/// /opds/series                /opds/series/issues?publisher=&series=&volume=
/// /opds/lists                 /opds/lists/<slug>
/// /opds/recent                /opds/search?q=QUERY (/opds/v2/search?query=QUERY)
/// /opds/opensearch.xml
/// /opds/issues/<fingerprint>/file/<file name> (or /file)   /cover   /pages/<n>?width=<max width>
/// ```
///
/// Acquisition feeds take `?page=N` and `?read=yes|no`. `/` redirects to `/opds`. Streaming a page
/// with GET (not HEAD) records it as the issue's reading progress. It never writes `_longbox.yml`.
public final class OPDSServer: @unchecked Sendable {
  public let library: Longbox.Library
  public let index: Longbox.Index
  let pageSize: Int
  private let lock = NSLock()

  /// A server for `library`, whose acquisition feeds list `pageSize` issues a page.
  public init(library: Longbox.Library, index: Longbox.Index, pageSize: Int = 50) {
    self.library = library
    self.index = index
    self.pageSize = pageSize
  }

  /// The answer to a request with `method` (such as `GET`) for `path`, with its `query` unparsed.
  public func respond(method: String, path: String, query: String) -> OPDSResponse {
    lock.lock()
    defer { lock.unlock() }
    guard method == "GET" || method == "HEAD" else { return .notFound }

    do {
      return try route(path: path, parameters: URLText.parameters(inQuery: query), isGet: method == "GET")
    } catch {
      return .text(error.localizedDescription, status: 404)
    }
  }

  // MARK: - Routing

  private func route(path rawPath: String, parameters: [String: String], isGet: Bool) throws -> OPDSResponse {
    let path = rawPath.hasSuffix("/") ? String(rawPath.dropLast()) : rawPath

    if path.isEmpty { return OPDSResponse(status: 302, headers: [("location", OPDSCatalog.atomPrefix)]) }
    if path == "/opds/opensearch.xml" { return openSearch() }
    if let match = path.wholeMatch(of: /\/opds\/issues\/([0-9a-fA-F]{64})\/file(\/[^\/]+)?/) {
      return try file(String(match.1))
    }
    if let match = path.wholeMatch(of: /\/opds\/issues\/([0-9a-fA-F]{64})\/cover/) {
      return try cover(String(match.1))
    }
    if let match = path.wholeMatch(of: /\/opds\/issues\/([0-9a-fA-F]{64})\/pages\/(\d+)/) {
      return try page(String(match.1), number: Int(match.2) ?? 0, width: parameters["width"], record: isGet)
    }
    if let match = path.wholeMatch(of: /\/opds\/v2(\/.*)?/) {
      return try feed(format: .json, path: String(match.1 ?? ""), parameters: parameters)
    }
    if let match = path.wholeMatch(of: /\/opds(\/.*)?/) {
      return try feed(format: .atom, path: String(match.1 ?? ""), parameters: parameters)
    }
    return .notFound
  }

  private func feed(format: OPDSFormat, path: String, parameters: [String: String]) throws -> OPDSResponse {
    let catalog = OPDSCatalog(
      library: library, index: index, format: format, read: parameters["read"], pageSize: pageSize)
    let page = Int(parameters["page"] ?? "") ?? 0

    let found: (feed: OPDS.Feed, kind: OPDSFeedKind)?
    switch path {
    case "": found = (catalog.root(), .navigation)
    case "/publishers": found = (try catalog.publishers(), .navigation)
    case "/series": found = (try catalog.series(), .navigation)
    case "/lists": found = (try catalog.lists(), .navigation)
    case "/recent": found = (try catalog.recent(page: page), .acquisition)
    case "/search": found = (try catalog.search(parameters["q"] ?? parameters["query"] ?? "", page: page), .acquisition)
    case "/series/issues":
      found = (
        try catalog.seriesIssues(
          publisher: parameters["publisher"] ?? "", series: parameters["series"] ?? "",
          volume: parameters["volume"] ?? "", page: page), .acquisition
      )
    default:
      if let match = path.wholeMatch(of: /\/publishers\/(.+)/) {
        found = (try catalog.publisherIssues(URLText.pathUnescaped(String(match.1)), page: page), .acquisition)
      } else if let match = path.wholeMatch(of: /\/lists\/(.+)/) {
        found = try catalog.listIssues(URLText.pathUnescaped(String(match.1)), page: page).map { ($0, .acquisition) }
      } else {
        found = nil
      }
    }
    guard let found else { return .notFound }

    if format == .json {
      return OPDSResponse(
        status: 200, headers: [("content-type", OPDS.MediaType.opdsJSON)], body: .data(try found.feed.json()))
    }
    let type = found.kind == .navigation ? OPDS.MediaType.navigationFeed : OPDS.MediaType.acquisitionFeed
    return OPDSResponse(status: 200, headers: [("content-type", type)], body: .data(found.feed.atom()))
  }

  // MARK: - Resources

  private func openSearch() -> OPDSResponse {
    let description = OPDSCatalog(library: library, index: index, format: .atom, read: nil).openSearchDescription()
    return OPDSResponse(
      status: 200, headers: [("content-type", OPDS.MediaType.openSearchDescription)], body: .data(description.xml()))
  }

  /// The issue with `fingerprint`, or else a not-found error.
  private func issue(_ fingerprint: String) throws -> Longbox.IssueDetails {
    guard let issue = try library.issue(fingerprint: fingerprint, index: index) else {
      throw OPDSServerError.noIssue(fingerprint)
    }
    return issue
  }

  private func file(_ fingerprint: String) throws -> OPDSResponse {
    let found = try issue(fingerprint)
    let images = Longbox.IssueImages(library: library, issue: found, index: index)
    guard images.isReachable else {
      return .text("\(found.path) is on \(found.root), which isn't reachable", status: 404)
    }
    let file = try library.url(of: found)
    let size = (try FileManager.default.attributesOfItem(atPath: file.path)[.size] as? NSNumber)?.intValue ?? 0
    let name = found.filename.replacingOccurrences(of: "\"", with: "'")
    return OPDSResponse(
      status: 200,
      headers: [
        ("content-type", OPDSMediaTypes.type(forExtension: file.pathExtension)), ("content-length", String(size)),
        ("content-disposition", "attachment; filename=\"\(name)\""),
      ],
      body: .file(file, size: size))
  }

  private func cover(_ fingerprint: String) throws -> OPDSResponse {
    let images = Longbox.IssueImages(library: library, issue: try issue(fingerprint), index: index)
    guard let cover = try images.cover() else { return .notFound }
    return OPDSResponse(status: 200, headers: [("content-type", cover.contentType)], body: .data(cover.data))
  }

  /// A streamed page; with `record`, it's also recorded as the issue's progress (read on its last page).
  private func page(_ fingerprint: String, number: Int, width: String?, record: Bool) throws -> OPDSResponse {
    let found = try issue(fingerprint)
    let images = Longbox.IssueImages(library: library, issue: found, index: index)
    let maxWidth = width.flatMap { Int($0) }
    let image = try images.page(number, maxWidth: maxWidth)
    if record, let pages = images.pageCount() {
      try library.recordProgress(for: found, page: number + 1, pages: pages)
    }
    return OPDSResponse(status: 200, headers: [("content-type", image.contentType)], body: .data(image.data))
  }
}
