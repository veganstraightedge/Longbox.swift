//
// Configuration+Editing.swift
// LongboxKit
//

import Foundation

extension Longbox.Configuration {
  /// Adds `values` to `list`, with whitespace squished, leaving out blanks and values already there,
  /// and sorts it.
  ///
  /// - Returns: The values added.
  @discardableResult
  public mutating func add(_ values: [String], to list: Longbox.ConfigurationList) -> [String] {
    var current = self[list]
    var added: [String] = []
    for value in values.map(Self.squished) where !value.isEmpty && !current.contains(value) {
      current.append(value)
      added.append(value)
    }
    self[list] = current.sorted()
    return added
  }

  /// Removes `values` from `list`.
  ///
  /// - Returns: The values removed.
  @discardableResult
  public mutating func remove(_ values: [String], from list: Longbox.ConfigurationList) -> [String] {
    let current = self[list]
    let removing = Set(values.map(Self.squished))
    self[list] = current.filter { !removing.contains($0) }
    return current.filter { removing.contains($0) }
  }

  /// Makes `alias` another name for the publisher `canonical`.
  ///
  /// - Throws: ``LongboxError/aliasInUse(_:canonical:)`` when `alias` already names another publisher.
  public mutating func addPublisherAlias(_ alias: String, for canonical: String) throws {
    var aliases = publisherAliases
    if let existing = aliases.first(where: { $0.value.contains(alias) })?.key {
      guard existing == canonical else { throw LongboxError.aliasInUse(alias, canonical: existing) }
      return
    }
    aliases[canonical, default: []].append(alias)
    aliases[canonical]?.sort()
    publisherAliases = aliases
  }

  /// Removes the alias `alias`, and its publisher's entry when it was the last.
  ///
  /// - Returns: The publisher it named, or nil when it was no alias.
  @discardableResult
  public mutating func removePublisherAlias(_ alias: String) -> String? {
    var aliases = publisherAliases
    guard let canonical = aliases.first(where: { $0.value.contains(alias) })?.key else { return nil }
    aliases[canonical]?.removeAll { $0 == alias }
    if aliases[canonical]?.isEmpty == true { aliases[canonical] = nil }
    publisherAliases = aliases
    return canonical
  }

  /// The canonical name of `publisher`: the publisher it's an alias of (in any case), or else itself.
  public func canonicalPublisher(_ publisher: String) -> String {
    let lowercase = publisher.lowercased()
    for (canonical, aliases) in publisherAliases where aliases.contains(where: { $0.lowercased() == lowercase }) {
      return canonical
    }
    return publishers.first { $0.lowercased() == lowercase } ?? publisher
  }

  /// The value of `key`, as lines to show, or nil when the key isn't set and has no default.
  public func lines(forKey key: String) -> [String]? {
    switch key {
    case "content_roots": return contentRoots.map { "\($0.id): \($0.path)" }
    case "exceptions": return exceptions
    case "filename_template": return [filenameTemplate]
    case "inbox_root": return inboxRoot.map { [$0] }
    case "name": return name.map { [$0] }
    case "organize": return [String(organize)]
    case "publisher_aliases":
      return publisherAliases.keys.sorted().flatMap { canonical in
        ["\(canonical):"] + (publisherAliases[canonical] ?? []).map { "  - \($0)" }
      }
    case "publishers": return publishers
    case "publishers_root": return publishersRoot.map { [$0] }
    case "tags": return tags
    case "version": return [String(version)]
    default: return rawLines(forKey: key)
    }
  }

  private subscript(list: Longbox.ConfigurationList) -> [String] {
    get {
      switch list {
      case .exceptions: exceptions
      case .publishers: publishers
      case .tags: tags
      }
    }
    set {
      switch list {
      case .exceptions: exceptions = newValue
      case .publishers: publishers = newValue
      case .tags: tags = newValue
      }
    }
  }

  private static func squished(_ value: String) -> String {
    value.split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }
}
