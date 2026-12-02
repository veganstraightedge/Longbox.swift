//
// Slug.swift
// LongboxKit
//

import Foundation

extension Longbox {
  /// The file names of Lists, smart lists and progress files, made from a name.
  public enum Slug {
    /// The slug of `name`, made unique among `taken`.
    ///
    /// Accents are dropped (NFKD, then combining marks removed), it's lowercased, and every run of
    /// characters other than `a-z` and `0-9` becomes one `-`. It's `untitled` when nothing is left,
    /// and gets `-2`, `-3`, … when it's one of `taken`.
    public static func make(_ name: String, avoiding taken: Set<String> = []) -> String {
      let combiningMarks: Set<Unicode.GeneralCategory> = [.nonspacingMark, .spacingMark, .enclosingMark]
      let folded = name.decomposedStringWithCompatibilityMapping.unicodeScalars
        .filter { !combiningMarks.contains($0.properties.generalCategory) }
      let lowercase = String(String.UnicodeScalarView(folded)).lowercased()

      var slug = ""
      for character in lowercase {
        if character.isASCII, character.isLetter || character.isNumber {
          slug.append(character)
        } else if !slug.hasSuffix("-") {
          slug.append("-")
        }
      }
      slug = slug.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
      if slug.isEmpty { slug = "untitled" }

      guard taken.contains(slug) else { return slug }
      var suffix = 2
      while taken.contains("\(slug)-\(suffix)") { suffix += 1 }
      return "\(slug)-\(suffix)"
    }
  }
}
