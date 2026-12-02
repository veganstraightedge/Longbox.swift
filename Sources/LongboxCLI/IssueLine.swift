//
// IssueLine.swift
// LongboxCLI
//

import Foundation
import LongboxKit

/// How the commands print issues, series and publishers.
enum IssueLine {
  /// An issue's file, in full.
  static func path(of issue: Longbox.IssueDetails, in library: Longbox.Library) -> String {
    (try? library.url(of: issue).path) ?? "\(issue.root):\(issue.path)"
  }

  /// A series: `Saga v01 (2012) [Image Comics] 3`.
  static func series(_ summary: Longbox.SeriesSummary) -> String {
    var words = [summary.series ?? "(no series)"]
    if let volume = summary.volume { words.append(String(format: "v%02d", volume)) }
    if let year = summary.firstYear { words.append("(\(year))") }
    words.append("[\(summary.publisher ?? "no publisher")]")
    words.append(String(summary.issueCount))
    return words.joined(separator: " ")
  }

  /// A publisher: `Image Comics 3`.
  static func publisher(_ summary: Longbox.PublisherSummary) -> String {
    "\(summary.name ?? "(no publisher)") \(summary.issueCount)"
  }
}
