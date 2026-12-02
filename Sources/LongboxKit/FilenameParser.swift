//
// FilenameParser.swift
// LongboxKit
//

import Foundation

extension Longbox {
  /// Reads the series, volume, number, year, publisher and tags from a comic's file name, by the rules
  /// of the scripts' `issues.rb`: `Series v## ### (yyyy) [Publisher] @Tag`.
  public enum FilenameParser {
    /// What `name`, a file name without its extension, says about the comic.
    public static func parse(_ name: String) -> ParsedFilename {
      var rest = name.replacingOccurrences(of: "_", with: " ")
      var parsed = ParsedFilename()

      parsed.tags = matches(of: /@(\w+)/, in: rest).map { String($0.1) }
      rest = rest.replacing(/@\w+/, with: "")

      if let publisher = rest.firstMatch(of: /\[([^\]]+)\]/) {
        parsed.publisher = String(publisher.1).trimmingCharacters(in: .whitespaces)
      }
      rest = rest.replacing(/\[[^\]]*\]/, with: "")

      if let year = rest.firstMatch(of: /\((\d{4})\)/) {
        parsed.year = Int(year.1)
      }
      rest = rest.replacing(/\([^)]*\)/, with: "")

      if let volume = rest.firstMatch(of: /(?i)\bv(\d+)(?:\.\d+)?\b/) {
        parsed.volume = Int(volume.1)
        rest.replaceSubrange(volume.range, with: "")
      }

      if let number = rest.firstMatch(of: /\b(\d{3})\b/) ?? rest.firstMatch(of: /#(\d+)\b/) {
        parsed.number = withoutLeadingZeros(String(number.1))
        rest.replaceSubrange(number.range, with: "")
      }

      let series = rest.split(whereSeparator: \.isWhitespace).joined(separator: " ")
      parsed.series = series.isEmpty ? nil : series
      return parsed
    }

    private static func matches(of pattern: Regex<(Substring, Substring)>, in text: String) -> [(Substring, Substring)] {
      text.matches(of: pattern).map(\.output)
    }

    private static func withoutLeadingZeros(_ digits: String) -> String {
      let trimmed = digits.drop { $0 == "0" }
      return trimmed.isEmpty ? "0" : String(trimmed)
    }
  }
}
