//
// ComicRackList.swift
// LongboxKit
//

import AEXML
import Foundation

extension Longbox {
  /// ComicRack reading lists (`.cbl`), shared widely by the community, to and from Lists.
  ///
  /// ```xml
  /// <ReadingList>
  ///   <Name>…</Name>
  ///   <Books>
  ///     <Book Series="Justice League of America" Number="8" Volume="2006" Year="2007">
  ///       <Database Name="cv" Series="18127" Issue="108582" />
  ///     </Book>
  ///   </Books>
  /// </ReadingList>
  /// ```
  ///
  /// `Volume` is the year the series began (as Comic Vine names volumes), `Year` the cover year.
  public struct ComicRackList {
    public let library: Library
    public let index: Index

    public init(library: Library, index: Index) {
      self.library = library
      self.index = index
    }

    /// Makes a List from the `.cbl` file at `file`, named as it says unless `name` is given.
    ///
    /// Each book is found in the index by a database id, or else by series (in any case) and number
    /// (ignoring leading zeros), preferring the same cover year, then the same volume or series
    /// start year. A book it can't find is kept as a missing reference: its ids, and
    /// "Series #Number (Year)" as its path.
    ///
    /// - Throws: ``LongboxError/notAComicRackList(_:)`` for a file that isn't one.
    public func importList(from file: URL, name: String? = nil) throws -> ComicRackImport {
      let document = try? AEXMLDocument(xml: Data(contentsOf: file))
      guard let root = document?.root, root.error == nil, root.name == "ReadingList" else {
        throw LongboxError.notAComicRackList(file.path)
      }

      let books = (root["Books"].all?.first?.children ?? []).filter { $0.name == "Book" }.map(Self.book(from:))
      let listName = name ?? root["Name"].value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
      var list = try library.createReadingList(named: listName)
      let years = try firstYears()
      var unresolved: [ComicRackBook] = []

      for book in books {
        if let issue = try find(book, firstYears: years) {
          list.items.append(issue.reference)
        } else {
          unresolved.append(book)
          list.items.append(IssueReference(path: book.description, identifiers: book.identifiers))
        }
      }
      try library.save(&list)
      return ComicRackImport(list: list, unresolved: unresolved)
    }

    /// Writes `list` as a `.cbl` file at `file`, leaving out missing items.
    ///
    /// Each issue it can find is a book with its series, number, series start year as volume, cover
    /// year and database ids.
    @discardableResult
    public func export(_ list: ReadingList, to file: URL) throws -> ComicRackExport {
      let issues = try list.items.compactMap { try index.resolve($0) }
      let years = try firstYears()

      let document = AEXMLDocument()
      let root = document.addChild(
        name: "ReadingList",
        attributes: [
          "xmlns:xsd": "http://www.w3.org/2001/XMLSchema", "xmlns:xsi": "http://www.w3.org/2001/XMLSchema-instance",
        ])
      root.addChild(name: "Name", value: list.name)
      root.addChild(name: "NumIssues", value: String(issues.count))
      let books = root.addChild(name: "Books")
      for issue in issues {
        var attributes: [String: String] = [:]
        let volume = (years[Self.seriesKey(issue.series, issue.volume)] ?? nil) ?? issue.year
        let values = [
          ("Series", issue.series), ("Number", issue.number), ("Volume", volume.map(String.init)),
          ("Year", issue.year.map(String.init)),
        ]
        for (name, value) in values {
          if let value, !value.isEmpty { attributes[name] = value }
        }
        let book = books.addChild(name: "Book", attributes: attributes)
        let databases = [
          ("cv", issue.identifiers.comicVine), ("gcd", issue.identifiers.grandComicsDatabase),
          ("metron", issue.identifiers.metron),
        ]
        for (name, id) in databases {
          if let id { book.addChild(name: "Database", attributes: ["Name": name, "Issue": id]) }
        }
      }

      try document.xml.write(to: file, atomically: true, encoding: .utf8)
      return ComicRackExport(written: issues.count, leftOut: list.items.count - issues.count)
    }

    // MARK: - Private

    private static func book(from element: AEXMLElement) -> ComicRackBook {
      var identifiers = MetadataIdentifiers()
      for database in element.children where database.name == "Database" {
        guard let id = database.attributes["Issue"], !id.isEmpty else { continue }
        switch database.attributes["Name"]?.lowercased() {
        case "cv": identifiers.comicVine = id
        case "gcd": identifiers.grandComicsDatabase = id
        case "metron": identifiers.metron = id
        default: continue
        }
      }
      return ComicRackBook(
        series: element.attributes["Series"] ?? "", number: element.attributes["Number"] ?? "",
        volume: element.attributes["Volume"].flatMap { Int($0) }, year: element.attributes["Year"].flatMap { Int($0) },
        identifiers: identifiers)
    }

    private func find(_ book: ComicRackBook, firstYears: [String: Int?]) throws -> IssueDetails? {
      if !book.identifiers.isEmpty, let found = try index.resolve(IssueReference(identifiers: book.identifiers)) {
        return found
      }
      let candidates = try index.issues(where: "lower(series) = lower(?)", [book.series], orderedBy: "root, path")
        .filter { Self.withoutLeadingZeros($0.number ?? "") == Self.withoutLeadingZeros(book.number) }
      return candidates.first { $0.year == book.year }
        ?? candidates.first { candidate in
          let started = firstYears[Self.seriesKey(candidate.series, candidate.volume)] ?? nil
          return candidate.volume == book.volume || started == book.volume
        }
        ?? candidates.first
    }

    /// The earliest year of the indexed issues of each series and volume.
    private func firstYears() throws -> [String: Int?] {
      var years: [String: Int?] = [:]
      for issue in try index.issues() {
        let key = Self.seriesKey(issue.series, issue.volume)
        years[key] = [years[key] ?? nil, issue.year].compactMap { $0 }.min()
      }
      return years
    }

    private static func seriesKey(_ series: String?, _ volume: Int?) -> String {
      "\(series ?? "")\u{1F}\(volume.map(String.init) ?? "")"
    }

    private static func withoutLeadingZeros(_ number: String) -> String {
      number.replacing(/^0+(?=\d)/, with: "")
    }
  }
}
