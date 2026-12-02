//
// OPDSCatalog.swift
// LongboxServer
//

import Foundation
import LongboxKit
import OPDS

/// A library's OPDS catalog, for OPDS 1.2 (Atom, under `/opds`) or OPDS 2.0 (JSON, under `/opds/v2`).
///
/// The root is a navigation feed: Publishers, Series, Lists, Recently Added, Search. Each
/// publisher, series, List, Recently Added and search result is an acquisition feed, a page of
/// ``pageSize`` issues at a time, with a Read facet (All, Read, Unread). An issue whose file can't
/// be reached is listed without acquisition or Page Streaming links.
struct OPDSCatalog {
  static let atomPrefix = "/opds"
  static let jsonPrefix = "/opds/v2"
  static let issuesPrefix = "/opds/issues"
  static let pageSize = 50

  /// The Read facet's links: title and `read` value.
  static let readFacets: [(title: String, value: String?)] = [("All", nil), ("Read", "yes"), ("Unread", "no")]

  let library: Longbox.Library
  let index: Longbox.Index
  let format: OPDSFormat
  /// `yes` or `no` limits acquisition feeds to read or unread issues; anything else is ignored.
  let read: String?
  let pageSize: Int

  init(library: Longbox.Library, index: Longbox.Index, format: OPDSFormat, read: String?, pageSize: Int = pageSize) {
    self.library = library
    self.index = index
    self.format = format
    self.read = ["yes", "no"].contains(read ?? "") ? read : nil
    self.pageSize = pageSize
  }

  var prefix: String { format == .json ? Self.jsonPrefix : Self.atomPrefix }

  // MARK: - Feeds

  func root() -> OPDS.Feed {
    navigationFeed(
      title: library.name, path: "",
      entries: [
        navigationLink("Publishers", "/publishers", kind: .navigation),
        navigationLink("Series", "/series", kind: .navigation),
        navigationLink("Lists", "/lists", kind: .navigation),
        navigationLink("Recently Added", "/recent", kind: .acquisition),
        navigationLink("Search", "/search", kind: .acquisition),
      ])
  }

  func publishers() throws -> OPDS.Feed {
    let entries = Longbox.PublisherSummary.summaries(of: try allIssues()).map { publisher in
      navigationLink(
        "\(publisher.name ?? "(no publisher)") (\(publisher.issueCount))",
        "/publishers/\(URLText.pathEscaped(publisher.name ?? ""))", kind: .acquisition)
    }
    return navigationFeed(title: "Publishers", path: "/publishers", entries: entries)
  }

  func publisherIssues(_ name: String, page: Int) throws -> OPDS.Feed {
    let issues = try allIssues().filter { ($0.publisher ?? "") == name }
    return try acquisitionFeed(
      title: name.isEmpty ? "(no publisher)" : name, path: "/publishers/\(URLText.pathEscaped(name))", issues: issues,
      page: page)
  }

  func series() throws -> OPDS.Feed {
    let entries = Longbox.SeriesSummary.summaries(of: try allIssues()).map { series in
      let query = URLText.form([
        ("publisher", series.publisher ?? ""), ("series", series.series ?? ""),
        ("volume", series.volume.map(String.init) ?? ""),
      ])
      return navigationLink(
        "\(Self.seriesTitle(series)) (\(series.issueCount))", "/series/issues?\(query)", kind: .acquisition)
    }
    return navigationFeed(title: "Series", path: "/series", entries: entries)
  }

  func seriesIssues(publisher: String, series: String, volume: String, page: Int) throws -> OPDS.Feed {
    let issues = try allIssues().filter {
      ($0.publisher ?? "") == publisher && ($0.series ?? "") == series
        && ($0.volume.map(String.init) ?? "") == volume
    }
    let query = URLText.form([("publisher", publisher), ("series", series), ("volume", volume)])
    return try acquisitionFeed(title: series, path: "/series/issues?\(query)", issues: issues, page: page)
  }

  func lists() throws -> OPDS.Feed {
    let entries = try library.readingLists().map { list in
      navigationLink(
        "\(list.name) (\(list.items.count))", "/lists/\(URLText.pathEscaped(list.slug))", kind: .acquisition)
    }
    return navigationFeed(title: "Lists", path: "/lists", entries: entries)
  }

  /// The issues of a List, in its order, leaving out missing ones; nil when there's no such List.
  func listIssues(_ slug: String, page: Int) throws -> OPDS.Feed? {
    guard let list = try? library.readingList(named: slug) else { return nil }
    let issues = try list.items.compactMap { try index.resolve($0) }
    return try acquisitionFeed(
      title: list.name, path: "/lists/\(URLText.pathEscaped(list.slug))", issues: issues, page: page)
  }

  func recent(page: Int) throws -> OPDS.Feed {
    let issues = try index.issues().sorted { ($0.added ?? 0, $1.path) > ($1.added ?? 0, $0.path) }
    return try acquisitionFeed(title: "Recently Added", path: "/recent", issues: issues, page: page)
  }

  func search(_ query: String, page: Int) throws -> OPDS.Feed {
    let issues = try library.search(Longbox.SearchQuery(query), in: index)
    return try acquisitionFeed(
      title: "Search: \(query)", path: "/search?\(URLText.form([("q", query)]))", issues: issues, page: page)
  }

  func openSearchDescription() -> OPDS.OpenSearchDescription {
    OPDS.OpenSearchDescription(
      shortName: library.name, description: "Search \(library.name)",
      urls: [
        OPDS.OpenSearchURL(type: OPDS.MediaType.acquisitionFeed, template: "\(Self.atomPrefix)/search?q={searchTerms}")
      ])
  }

  // MARK: - Private

  private func allIssues() throws -> [Longbox.IssueDetails] {
    try index.search(Longbox.SearchQuery(""))
  }

  private static func seriesTitle(_ series: Longbox.SeriesSummary) -> String {
    [
      series.series ?? "(no series)", series.volume.map { String(format: "v%02d", $0) },
      series.firstYear.map { "(\($0))" },
    ]
    .compactMap { $0 }.joined(separator: " ")
  }

  private func feedType(_ kind: OPDSFeedKind) -> String {
    if format == .json { return OPDS.MediaType.opdsJSON }
    return kind == .navigation ? OPDS.MediaType.navigationFeed : OPDS.MediaType.acquisitionFeed
  }

  private func navigationLink(_ title: String, _ path: String, kind: OPDSFeedKind) -> OPDS.Link {
    OPDS.Link(href: "\(prefix)\(path)", rels: ["subsection"], type: feedType(kind), title: title)
  }

  private var searchLink: OPDS.Link {
    if format == .json {
      return OPDS.Link(href: "\(prefix)/search{?query}", rels: ["search"], type: OPDS.MediaType.opdsJSON, templated: true)
    }
    return OPDS.Link(href: "\(prefix)/opensearch.xml", rels: ["search"], type: OPDS.MediaType.openSearchDescription)
  }

  private func commonLinks(_ path: String, kind: OPDSFeedKind) -> [OPDS.Link] {
    [
      OPDS.Link(href: "\(prefix)\(path)", rels: ["self"], type: feedType(kind)),
      OPDS.Link(href: prefix, rels: ["start"], type: feedType(.navigation)),
      searchLink,
    ]
  }

  private func navigationFeed(title: String, path: String, entries: [OPDS.Link]) -> OPDS.Feed {
    var links: [OPDS.Link] = []
    for link in commonLinks(path, kind: .navigation) where !links.contains(where: { $0.href == link.href }) {
      links.append(link)
    }
    return OPDS.Feed(identifier: "urn:longbox:\(library.id):\(path)", title: title, links: links, navigation: entries)
  }

  private func acquisitionFeed(
    title: String, path: String, issues: [Longbox.IssueDetails], page requested: Int
  ) throws -> OPDS.Feed {
    let issues = try readFiltered(issues)
    let page = max(requested, 1)
    let lastPage = max((issues.count + pageSize - 1) / pageSize, 1)
    let start = (page - 1) * pageSize
    let onPage = start < issues.count ? Array(issues[start..<min(start + pageSize, issues.count)]) : []
    let maker = OPDSPublicationMaker(library: library, index: index)

    return OPDS.Feed(
      identifier: "urn:longbox:\(library.id):\(path)",
      title: title,
      links: commonLinks(pathWith(path, read: read, page: page), kind: .acquisition)
        + pagingLinks(path, page: page, lastPage: lastPage),
      publications: onPage.map(maker.publication(for:)),
      facetGroups: [readFacets(path)],
      numberOfItems: issues.count,
      itemsPerPage: pageSize,
      currentPage: format == .json ? page : nil,
      startIndex: format == .json ? nil : start + 1
    )
  }

  private func readFiltered(_ issues: [Longbox.IssueDetails]) throws -> [Longbox.IssueDetails] {
    guard let read else { return issues }
    let readIDs = try library.readIssueIDs(in: index)
    return issues.filter { readIDs.contains($0.id ?? -1) == (read == "yes") }
  }

  private func readFacets(_ path: String) -> OPDS.FacetGroup {
    let links = Self.readFacets.map { facet in
      OPDS.Link(
        href: "\(prefix)\(pathWith(path, read: facet.value, page: 1))", rels: [OPDS.Relation.facet],
        type: feedType(.acquisition), title: facet.title, facetGroup: "Read", isActiveFacet: facet.value == read)
    }
    return OPDS.FacetGroup(title: "Read", links: links)
  }

  private func pagingLinks(_ path: String, page: Int, lastPage: Int) -> [OPDS.Link] {
    var links = [pageLink(path, "first", 1), pageLink(path, "last", lastPage)]
    if page > 1 { links.append(pageLink(path, "previous", page - 1)) }
    if page < lastPage { links.append(pageLink(path, "next", page + 1)) }
    return links
  }

  private func pageLink(_ path: String, _ rel: String, _ number: Int) -> OPDS.Link {
    OPDS.Link(href: "\(prefix)\(pathWith(path, read: read, page: number))", rels: [rel], type: feedType(.acquisition))
  }

  /// The path with the read facet and page number, leaving out the defaults.
  private func pathWith(_ path: String, read: String?, page: Int) -> String {
    var parameters: [String] = []
    if let read { parameters.append("read=\(read)") }
    if page > 1 { parameters.append("page=\(page)") }
    guard !parameters.isEmpty else { return path }
    return path + (path.contains("?") ? "&" : "?") + parameters.joined(separator: "&")
  }
}
