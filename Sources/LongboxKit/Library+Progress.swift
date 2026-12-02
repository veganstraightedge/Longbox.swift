//
// Library+Progress.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox.Library {
  /// How far into `issue` a person has read, or nil if they haven't opened it.
  public func progress(for issue: Longbox.IssueDetails) throws -> Longbox.ProgressEntry? {
    try progressEntries(series: issue.series).first { $0.reference.matches(issue) }
  }

  /// Notes that `issue` was left at `page` (counting from 1) of `pages`; reaching the last page reads it.
  public func recordProgress(for issue: Longbox.IssueDetails, page: Int, pages: Int) throws {
    let read = (try progress(for: issue)?.read ?? false) || (pages > 0 && page >= pages)
    try update(
      Longbox.ProgressEntry(reference: issue.reference, page: page, pages: pages, read: read, updated: Date()),
      for: issue)
  }

  /// Marks `issue` read, or unread.
  public func markRead(_ issue: Longbox.IssueDetails, read: Bool) throws {
    let existing = try progress(for: issue)
    let pages = existing?.pages ?? issue.pageCount ?? 0
    try update(
      Longbox.ProgressEntry(
        reference: issue.reference, page: existing?.page ?? (read ? pages : 0), pages: pages, read: read,
        updated: Date()),
      for: issue)
  }

  /// The progress entries of the series named `series` (nil for issues with no series).
  public func progressEntries(series: String?) throws -> [Longbox.ProgressEntry] {
    try progressFiles.text(slug: Self.progressSlug(series: series)).map(Self.entries(inYAML:)) ?? []
  }

  /// The row ids in `index` of every issue that has been read.
  public func readIssueIDs(in index: Longbox.Index) throws -> Set<Int64> {
    var ids: Set<Int64> = []
    for entry in try allProgressEntries() where entry.read {
      if let id = try index.resolve(entry.reference)?.id { ids.insert(id) }
    }
    return ids
  }

  /// The issues in progress: left past their first page and not read, most recently read first.
  public func inProgressIssues(in index: Longbox.Index) throws -> [Longbox.IssueDetails] {
    let entries = try allProgressEntries()
      .filter { $0.page > 1 && !$0.read }
      .sorted { ($0.updated ?? .distantPast) > ($1.updated ?? .distantPast) }
    var seen: Set<Int64> = []
    return try entries.compactMap { entry in
      guard let issue = try index.resolve(entry.reference), seen.insert(issue.id ?? -1).inserted else { return nil }
      return issue
    }
  }

  /// Every progress entry, of every series.
  private func allProgressEntries() throws -> [Longbox.ProgressEntry] {
    try progressFiles.slugs().flatMap { slug in
      try progressFiles.text(slug: slug).map(Self.entries(inYAML:)) ?? []
    }
  }

  // MARK: - Private

  private var progressFiles: StateFiles { StateFiles(folder: stateFolder.appending(path: "progress")) }

  private static func progressSlug(series: String?) -> String {
    Longbox.Slug.make(series ?? "")
  }

  private static func entries(inYAML yaml: String) throws -> [Longbox.ProgressEntry] {
    try YAMLNodes.mapping(fromYAML: yaml)["issues"]?.sequence?.map(Longbox.ProgressEntry.init(node:)) ?? []
  }

  /// Puts `entry` in the file for the series of `issue`, in place of the entry for the same issue.
  private func update(_ entry: Longbox.ProgressEntry, for issue: Longbox.IssueDetails) throws {
    var entries = try progressEntries(series: issue.series)
    if let index = entries.firstIndex(where: { $0.reference.matches(issue) }) {
      entries[index] = entry
    } else {
      entries.append(entry)
    }
    try writeProgressEntries(entries, series: issue.series)
  }

  /// Writes `entries` as the progress of the series named `series`.
  func writeProgressEntries(_ entries: [Longbox.ProgressEntry], series: String?) throws {
    let yaml = try YAMLNodes.serialized(YAMLNodes.mapping([("issues", Node(entries.map(\.node)))]))
    try progressFiles.write(yaml, slug: Self.progressSlug(series: series))
  }
}
