//
// ScanState.swift
// LongboxKit
//

import ComicInfo
import Foundation

extension Longbox {
  /// A scan in progress: the files to look at, and what's been found.
  struct ScanState {
    /// Every comic file in the reachable roots, with its root.
    let files: [(root: ContentRoot, url: URL, path: String)]
    /// The reachable roots, in order.
    let roots: [ContentRoot]
    let cleaner: ComicInfo.FilenameCleaner
    let covers: Bool
    /// The indexed issues of each reachable root not yet seen, by path.
    var unseen: [String: [String: IssueDetails]]
    var next = 0
    var report = ScanReport()

    var isDone: Bool { next >= files.count }

    var progress: ScanProgress {
      ScanProgress(scanned: next, total: files.count, root: next > 0 ? files[next - 1].root.id : roots.first?.id)
    }
  }
}
