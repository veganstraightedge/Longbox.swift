//
// Timestamp.swift
// LongboxKit
//

import Foundation

extension Longbox {
  /// The times Longbox writes into its files: ISO 8601 in UTC, to the second (`2026-12-02T01:00:35Z`).
  public enum Timestamp {
    /// `date` as Longbox writes it, in UTC, without fractions of a second.
    public static func string(from date: Date) -> String {
      date.formatted(.iso8601.year().month().day().time(includingFractionalSeconds: false).timeZone(separator: .omitted))
    }

    /// The time `string` names, in ISO 8601 with any time zone, or nil when it names none.
    public static func date(from string: String) -> Date? {
      try? Date(string, strategy: .iso8601)
    }
  }
}
