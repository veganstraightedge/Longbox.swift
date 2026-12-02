//
// Library+Pending.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// The queued changes, oldest first.
  public func pendingChanges() throws -> [Longbox.PendingChange] {
    let files = pendingFiles
    return try files.slugs().compactMap { id in
      try files.text(slug: id).map { try Longbox.PendingChange(id: id, yaml: $0) }
    }
    .sorted { ($0.created ?? .distantPast, $0.id) < ($1.created ?? .distantPast, $1.id) }
  }

  /// Queues `changes` to the `ComicInfo.xml` of `issue`, merging them into an edit already queued for it.
  ///
  /// When `index` is given, the changes show in it straight away.
  public func queueEdit(
    of issue: Longbox.IssueDetails, changes: [String: String], index: Longbox.Index? = nil
  ) throws {
    var change =
      try pendingChange(for: issue, kind: .edit) ?? Longbox.PendingChange(reference: issue.reference, kind: .edit)
    change.changes.merge(changes) { _, new in new }
    try save(change)
    if let index { try index.save(issue.applying(changes)) }
  }

  /// Queues a move of `issue` to `destination` (a content root and path), replacing the destination
  /// of a move already queued for it.
  public func queueMove(of issue: Longbox.IssueDetails, to destination: Longbox.IssueReference) throws {
    var change =
      try pendingChange(for: issue, kind: .move) ?? Longbox.PendingChange(reference: issue.reference, kind: .move)
    change.destination = Longbox.IssueReference(root: destination.root, path: destination.path)
    try save(change)
  }

  /// Removes a queued change.
  public func removePendingChange(_ change: Longbox.PendingChange) throws {
    try pendingFiles.remove(slug: change.id)
  }

  /// Writes a queued change to its file.
  func save(_ change: Longbox.PendingChange) throws {
    try pendingFiles.write(change.yaml(), slug: change.id)
  }

  private func pendingChange(for issue: Longbox.IssueDetails, kind: Longbox.PendingKind) throws -> Longbox.PendingChange? {
    try pendingChanges().first { $0.kind == kind && $0.reference.matches(issue) }
  }

  private var pendingFiles: StateFiles { StateFiles(folder: stateFolder.appending(path: "pending")) }
}
