//
// Index+Search.swift
// LongboxKit
//

import Foundation

extension Longbox.Index {
  /// The issues that match every term of `query`, sorted by publisher, series, volume, number
  /// (in natural order) and path.
  ///
  /// - Parameter readIssues: The row ids of the issues that have been read, for `read:yes|no`.
  public func search(_ query: Longbox.SearchQuery, readIssues: Set<Int64> = []) throws -> [Longbox.IssueDetails] {
    var conditions = ["1"]
    var values: [SQLiteDatabase.Value] = []
    var wantsRead: Bool?

    for term in query.terms {
      switch term {
      case .text(let text):
        conditions.append("id IN (SELECT rowid FROM issues_fts WHERE issues_fts MATCH ?)")
        values.append(Self.fullTextPrefix(text))
      case .field(.read, let value):
        wantsRead = value.lowercased() == "yes"
      case .field(.missing, _):
        conditions.append("metadata_source = ?")
        values.append(Longbox.MetadataSource.filename.rawValue)
      case .field(let field, let value):
        let columns = Self.columns(for: field)
        if [.year, .volume].contains(field) {
          conditions.append("\(columns[0]) = ?")
          values.append(Int(value) ?? Int.min)
        } else if field == .number {
          conditions.append("\(columns[0]) = ?")
          values.append(value)
        } else {
          conditions.append("(" + columns.map { "\($0) LIKE ? ESCAPE '\\'" }.joined(separator: " OR ") + ")")
          values.append(contentsOf: columns.map { _ in Self.substringPattern(value) })
        }
      case .exactField(let field, let value):
        let columns = Self.columns(for: field)
        if value.isEmpty {
          conditions.append("(" + columns.map { "(\($0) IS NULL OR \($0) = '')" }.joined(separator: " OR ") + ")")
        } else if [.year, .volume].contains(field) {
          conditions.append("\(columns[0]) = ?")
          values.append(Int(value) ?? Int.min)
        } else {
          conditions.append("(" + columns.map { "lower(\($0)) = lower(?)" }.joined(separator: " OR ") + ")")
          values.append(contentsOf: columns.map { _ in value })
        }
      }
    }

    var results = try issues(where: conditions.joined(separator: " AND "), values)
    if let wantsRead {
      results = results.filter { readIssues.contains($0.id ?? -1) == wantsRead }
    }
    return Self.sorted(results)
  }

  /// `issues` sorted by publisher, series, volume, number (in natural order) and path.
  public static func sorted(_ issues: [Longbox.IssueDetails]) -> [Longbox.IssueDetails] {
    issues.sorted { first, second in
      let orders = [
        compare(first.publisher, second.publisher),
        compare(first.series, second.series),
        compare(first.volume.map(String.init), second.volume.map(String.init)),
        compare(first.number, second.number),
        compare(first.path, second.path),
      ]
      return orders.first { $0 != .orderedSame } == .orderedAscending
    }
  }

  // MARK: - Private

  private static func compare(_ first: String?, _ second: String?) -> ComparisonResult {
    (first ?? "").localizedStandardCompare(second ?? "")
  }

  private static func columns(for field: Longbox.SearchField) -> [String] {
    switch field {
    case .arc: ["story_arc"]
    case .artist: ["penciller", "inker", "colorist", "cover_artist"]
    case .character: ["characters"]
    case .format: ["format"]
    case .genre: ["genre"]
    case .imprint: ["imprint"]
    case .missing: ["metadata_source"]
    case .number: ["number"]
    case .path: ["path"]
    case .publisher: ["publisher"]
    case .read: []
    case .series: ["series"]
    case .tag: ["tags"]
    case .team: ["teams"]
    case .title: ["title"]
    case .volume: ["volume"]
    case .writer: ["writer"]
    case .year: ["year"]
    }
  }

  /// A `LIKE` pattern matching `value` anywhere, with its wildcards escaped.
  private static func substringPattern(_ value: String) -> String {
    let escaped =
      value
      .replacingOccurrences(of: "\\", with: "\\\\")
      .replacingOccurrences(of: "%", with: "\\%")
      .replacingOccurrences(of: "_", with: "\\_")
    return "%\(escaped)%"
  }

  /// An FTS5 query matching `text` as a phrase whose last word may continue: `"fall in lo"*`.
  private static func fullTextPrefix(_ text: String) -> String {
    "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\"*"
  }
}
