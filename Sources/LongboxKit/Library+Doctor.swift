//
// Library+Doctor.swift
// LongboxKit
//

import ComicBook
import Foundation

extension Longbox.Library {
  /// Finds duplicates, issues missing metadata, unreadable archives and files that aren't `.cbz`.
  ///
  /// Archives are opened only in reachable content roots; the rest come from the index.
  public func doctor(index: Longbox.Index) throws -> Longbox.DoctorReport {
    var report = Longbox.DoctorReport()
    let issues = Longbox.Index.sorted(try index.issues())

    let groups = Dictionary(grouping: issues) { "\($0.fingerprint):\($0.size)" }
    report.duplicates = groups.values.filter { $0.count > 1 }
      .map { $0.sorted { $0.path < $1.path } }
      .sorted { $0[0].path < $1[0].path }
    report.missingMetadata = issues.filter { $0.metadataSource == .filename }
    report.notCBZ = issues.filter { $0.format != "cbz" }

    var reachable: [String: Bool] = [:]
    for root in configuration.contentRoots {
      reachable[root.id] = isReachable(root)
      if reachable[root.id] == false { report.unreachableRoots.append(root.id) }
    }
    for issue in issues where reachable[issue.root] == true {
      let file = try url(of: issue)
      let pages = try? ComicBook(path: file.path).pages()
      if pages == nil { report.unreadable.append(issue) }
    }
    return report
  }
}
