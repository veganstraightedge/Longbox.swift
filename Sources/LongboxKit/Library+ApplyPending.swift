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
    let originals = originals ?? .trash(fallback: stateFolder.appending(path: "originals"))
    var report = Longbox.PendingReport()

    for change in try pendingChanges() {
      guard let issue = try index.resolve(change.reference) else {
        report.conflicts.append(Longbox.PendingConflict(change: change, problem: .missing))
        continue
      }
      let destinationRoot = try change.destination?.root.map { try contentRoot(id: $0) }
      guard isReachable(try contentRoot(id: issue.root)), destinationRoot.map(isReachable) ?? true else {
        report.waiting.append(change)
        continue
      }

      let file = try url(of: issue)
      if let fingerprint = change.reference.fingerprint, try Longbox.Fingerprint.of(file) != fingerprint {
        report.conflicts.append(Longbox.PendingConflict(change: change, problem: .changedSinceQueued))
        continue
      }

      do {
        switch change.kind {
        case .edit:
          try applyEdit(change, to: issue, at: file, index: index, originals: originals)
        case .move:
          guard let destinationRoot, let path = change.destination?.path,
            !FileManager.default.fileExists(atPath: url(of: destinationRoot).appending(path: path).path)
          else {
            report.conflicts.append(Longbox.PendingConflict(change: change, problem: .destinationExists))
            continue
          }
          try move(issue, toRoot: destinationRoot.id, path: path, index: index)
        }
        try removePendingChange(change)
        report.applied.append(change)
      } catch {
        report.conflicts.append(Longbox.PendingConflict(change: change, problem: .failed(error.localizedDescription)))
      }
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
    try index.remove(root: issue.root, path: issue.path)
    try index.save(
      Longbox.IssueDetails.read(written, root: root.id, path: path, cleaner: configuration.filenameCleaner))
  }
}
