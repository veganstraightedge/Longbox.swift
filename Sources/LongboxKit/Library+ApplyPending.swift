//
// Library+ApplyPending.swift
// LongboxKit
//

import Foundation

extension Longbox.Library {
  /// Applies the queued changes whose content roots are reachable, oldest first.
  ///
  /// A change whose file's fingerprint no longer matches what was queued, whose issue is missing,
  /// or whose destination is taken is a conflict: it's kept and reported, never applied. Read-only
  /// formats are converted to `.cbz` to take an edit, the original going to `originals`.
  @discardableResult
  public func applyPendingChanges(
    index: Longbox.Index, originals: Longbox.OriginalsDisposal? = nil
  ) throws -> Longbox.PendingReport {
    var report = Longbox.PendingReport()
    for change in try pendingChanges() {
      let applied = try applyPendingChange(change, index: index, originals: originals)
      report.applied += applied.applied
      report.conflicts += applied.conflicts
      report.waiting += applied.waiting
    }
    return report
  }

  /// Applies one queued change, as ``applyPendingChanges(index:originals:)`` does.
  ///
  /// With `force`, an edit or move is applied even though the file changed since it was queued
  /// (resolving that conflict by writing anyway). A missing issue or a taken destination is still a
  /// conflict: nothing is ever overwritten.
  @discardableResult
  public func applyPendingChange(
    _ change: Longbox.PendingChange, index: Longbox.Index, originals: Longbox.OriginalsDisposal? = nil,
    force: Bool = false
  ) throws -> Longbox.PendingReport {
    let originals = originals ?? .trash(fallback: stateFolder.appending(path: "originals"))
    var report = Longbox.PendingReport()
    let conflict = { (problem: Longbox.PendingProblem) -> Longbox.PendingReport in
      report.conflicts.append(Longbox.PendingConflict(change: change, problem: problem))
      return report
    }

    guard let issue = try index.resolve(change.reference) else { return conflict(.missing) }
    let destinationRoot = try change.destination?.root.map { try contentRoot(id: $0) }
    guard isReachable(try contentRoot(id: issue.root)), destinationRoot.map(isReachable) ?? true else {
      report.waiting.append(change)
      return report
    }

    let file = try url(of: issue)
    if !force, let fingerprint = change.reference.fingerprint, try Longbox.Fingerprint.of(file) != fingerprint {
      return conflict(.changedSinceQueued)
    }

    do {
      switch change.kind {
      case .edit:
        try applyEdit(change, to: issue, at: file, index: index, originals: originals)
      case .move:
        guard let destinationRoot, let path = change.destination?.path,
          !FileManager.default.fileExists(atPath: url(of: destinationRoot).appending(path: path).path)
        else { return conflict(.destinationExists) }
        try move(issue, toRoot: destinationRoot.id, path: path, index: index)
      }
      try removePendingChange(change)
      report.applied.append(change)
    } catch {
      return conflict(.failed(error.localizedDescription))
    }
    return report
  }

  private func applyEdit(
    _ change: Longbox.PendingChange, to issue: Longbox.IssueDetails, at file: URL, index: Longbox.Index,
    originals: Longbox.OriginalsDisposal
  ) throws {
    let written = try Longbox.ComicInfoWriter.write(change.changes, to: file, originals: originals)
    let root = try contentRoot(id: issue.root)
    let path = location(of: written)?.path ?? issue.path
    var edited = try Longbox.IssueDetails.read(written, root: root.id, path: path, cleaner: configuration.filenameCleaner)
    edited.added = issue.added
    try index.remove(root: issue.root, path: issue.path)
    try index.save(edited)
  }
}
