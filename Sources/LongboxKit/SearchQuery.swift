//
// SearchQuery.swift
// LongboxKit
//

extension Longbox {
  /// A search, such as `publisher:Image writer:"Kelly Sue" saga`.
  ///
  /// Terms are separated by spaces, and all of them have to match. A term is `field:value`,
  /// `field:"quoted value"`, or bare text, which is searched for in every full-text column. A field
  /// that isn't a ``SearchField`` is an error. `field:=value` (or `field:="quoted value"`) matches
  /// the whole value, in any case, and `field:=""` issues without one.
  public struct SearchQuery: Equatable, Hashable, Sendable {
    /// The query as written.
    public var text: String

    /// The terms in the query.
    public var terms: [SearchTerm]

    /// Reads the query `text`.
    ///
    /// - Throws: ``LongboxError/invalidQuery(_:)`` for an unclosed quote, an unknown field, a field
    ///   with no value, or a `read:` or `missing:` value it doesn't know.
    public init(_ text: String) throws {
      self.text = text
      terms = try Self.words(in: text).map(Self.term(from:))
    }

    /// Reads a query given as command-line arguments, where the shell has already removed the quotes:
    /// each argument is one term, even when it has spaces in it.
    public init(arguments: [String]) throws {
      try self.init(arguments.map(Self.quotedIfSpaced).joined(separator: " "))
    }

    private static func quotedIfSpaced(_ argument: String) -> String {
      guard argument.contains(where: \.isWhitespace), !argument.contains("\"") else { return argument }
      if let colon = argument.firstIndex(of: ":"), SearchField(rawValue: argument[..<colon].lowercased()) != nil {
        return "\(argument[...colon])\"\(argument[argument.index(after: colon)...])\""
      }
      return "\"\(argument)\""
    }

    private static func term(from word: String) throws -> SearchTerm {
      guard let colon = word.firstIndex(of: ":"), !word[..<colon].isEmpty,
        word[..<colon].allSatisfy({ $0.isASCII && $0.isLetter })
      else { return .text(unquoted(word)) }
      let name = word[..<colon].lowercased()
      guard let field = SearchField(rawValue: name) else { throw LongboxError.invalidQuery("unknown field \(name)") }

      var value = unquoted(String(word[word.index(after: colon)...]))
      let isExact = value.hasPrefix("=")
      if isExact { value.removeFirst() }
      if isExact, field != .read, field != .missing { return .exactField(field, value) }
      guard !value.isEmpty else { throw LongboxError.invalidQuery("no value for \(word)") }
      if field == .read, !["yes", "no"].contains(value.lowercased()) {
        throw LongboxError.invalidQuery("read: takes yes or no")
      }
      if field == .missing, value.lowercased() != "metadata" {
        throw LongboxError.invalidQuery("missing: takes metadata")
      }
      return .field(field, value)
    }

    /// Splits `text` at spaces outside double quotes, keeping the quotes.
    private static func words(in text: String) throws -> [String] {
      var words: [String] = []
      var word = ""
      var isQuoted = false
      for character in text {
        if character == "\"" { isQuoted.toggle() }
        if character.isWhitespace, !isQuoted {
          if !word.isEmpty { words.append(word) }
          word = ""
        } else {
          word.append(character)
        }
      }
      if isQuoted { throw LongboxError.invalidQuery("unclosed quote in \(word)") }
      if !word.isEmpty { words.append(word) }
      return words
    }

    private static func unquoted(_ value: String) -> String {
      value.replacingOccurrences(of: "\"", with: "")
    }
  }
}
