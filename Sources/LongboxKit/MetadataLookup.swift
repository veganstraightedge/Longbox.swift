//
// MetadataLookup.swift
// LongboxKit
//

import ComicInfo
import ComicInfoComicVine
import ComicInfoGrandComicsDatabase
import ComicInfoLocal
import ComicInfoMetron
import Foundation

extension Longbox {
  /// Looks up issue details in the online comic databases, through ComicInfoLocal's shared cache.
  ///
  /// Fetching asks the online sources and keeps what they answer in the cache; matching and reading
  /// details come from the cache alone, so they work offline.
  public struct MetadataLookup: Sendable {
    /// The cache, which is also the source matches and details are read from.
    public let local: Local
    /// The online sources fetching asks.
    public let online: [any ComicInfo.MetadataSource]

    public init(local: Local, online: [any ComicInfo.MetadataSource]) {
      self.local = local
      self.online = online
    }

    /// A lookup through the shared cache, asking Metron and Comic Vine when `credentials` has their
    /// keys, and the Grand Comics Database, each keeping what it answers in the cache.
    public init(credentials: Credentials, local: Local = Local(), userAgent: String = "Longbox/\(Longbox.version)") {
      var sources: [any ComicInfo.MetadataSource] = []
      if let token = credentials.metronToken {
        sources.append(Metron(token: token, userAgent: userAgent, recorder: local.recorder(for: .metron)))
      }
      if let key = credentials.comicVineAPIKey {
        sources.append(ComicVine(apiKey: key, userAgent: userAgent, recorder: local.recorder(for: .comicVine)))
      }
      sources.append(
        GrandComicsDatabase(userAgent: userAgent, recorder: local.recorder(for: .grandComicsDatabase)))
      self.init(local: local, online: sources)
    }

    /// What to look `issue` up by: its series, number, volume, year and publisher.
    public static func query(for issue: IssueDetails) -> ComicInfo.Issue {
      ComicInfo.Issue(
        number: issue.number, publisher: issue.publisher, series: issue.series, volume: issue.volume,
        year: issue.year)
    }

    /// Asks each online source that can search for `issue`, and fetches the details of its best
    /// `limit` matches into the cache.
    ///
    /// - Returns: A line for each source that couldn't search or failed, saying why.
    public func fetch(for issue: ComicInfo.Issue, limit: Int = 1) async -> [String] {
      var problems: [String] = []
      for source in online {
        if let missing = source.missingDetails(for: issue) {
          problems.append(missing)
          continue
        }
        do {
          for match in try await source.matches(for: issue).prefix(limit) {
            _ = try await source.issue(for: match)
          }
        } catch {
          problems.append("\(source.name): \(error.localizedDescription)")
        }
      }
      return problems
    }

    /// The kept issues that might be `issue`, best first.
    public func matches(for issue: ComicInfo.Issue) async throws -> [ComicInfo.Match] {
      guard local.missingDetails(for: issue) == nil else { return [] }
      return try await local.matches(for: issue)
    }

    /// The kept details of the match with id `matchID` among the matches for `issue`.
    ///
    /// - Throws: ``LongboxError/noSuchMatch(_:)`` when there's no such match.
    public func issue(matchID: String, for issue: ComicInfo.Issue) async throws -> ComicInfo.Issue {
      guard let match = try await matches(for: issue).first(where: { $0.id == matchID }) else {
        throw LongboxError.noSuchMatch(matchID)
      }
      return try await local.issue(for: match)
    }

    /// The `ComicInfo.xml` changes that fill the blanks of `current` from `found`, by element name.
    public static func changes(
      fillingBlanksOf current: ComicInfo.Issue, with found: ComicInfo.Issue
    ) throws -> [String: String] {
      let before = try fields(of: current)
      let after = try fields(of: current.fillingBlanks(from: found))
      var changes: [String: String] = [:]
      for (element, key) in ComicInfoElements.codingKeys where before[key] == nil {
        guard let value = after[key] else { continue }
        changes[element] = "\(value)"
      }
      return changes
    }

    private static func fields(of issue: ComicInfo.Issue) throws -> [String: Any] {
      let data = try JSONEncoder().encode(issue)
      return try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
    }
  }
}
