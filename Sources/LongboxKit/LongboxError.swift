//
// LongboxError.swift
// LongboxKit
//

import Foundation

/// The errors LongboxKit throws.
public enum LongboxError: Error, Equatable, LocalizedError {
  /// A folder with no `_longbox.yml`.
  case notALibrary(String)
  /// A folder that already holds a `_longbox.yml`.
  case alreadyALibrary(String)
  /// A Longbox file whose YAML isn't what Longbox expects.
  case invalidYAML(String)
  /// A content root id that `_longbox.yml` doesn't list.
  case unknownContentRoot(String)
  /// A content root that isn't reachable now, such as a drive that isn't plugged in.
  case unreachableContentRoot(String)
  /// A List, or smart list, with no file.
  case noSuchList(String)
  /// A position outside a List.
  case noSuchListItem(Int)
  /// A file that isn't in the library.
  case notInLibrary(String)
  /// A search query that can't be read.
  case invalidQuery(String)
  /// A publisher alias that already names another publisher.
  case aliasInUse(String, canonical: String)
  /// Organizing asked of a library whose `organize` setting is off.
  case organizingIsOff
  /// A `ComicInfo.xml` element that ComicInfo doesn't have.
  case unknownElement(String)
  /// A value an element can't take, such as a year that isn't a number.
  case invalidValue(String, String)
  /// A file already where another would go.
  case destinationExists(String)
  /// A sync destination inside the library itself.
  case destinationInsideLibrary(String)
  /// A credentials file that others than its owner can read.
  case credentialsNotPrivate(String)
  /// A metadata match id that isn't among the matches.
  case noSuchMatch(String)
  /// A page number a comic doesn't have, counting from 0.
  case noSuchPage(Int)
  /// An image that can't be read, by its name in the comic.
  case unreadableImage(String)
  /// A comic book source that isn't registered.
  case noSuchSource(String)
  /// A comic book source name already registered.
  case sourceExists(String)
  /// An OPDS source URL that isn't http or https.
  case invalidSourceURL(String)
  /// A file that isn't a ComicRack reading list.
  case notAComicRackList(String)

  public var errorDescription: String? {
    switch self {
    case .notALibrary(let path): "Not a Longbox library (no _longbox.yml): \(path)"
    case .alreadyALibrary(let path): "Already a Longbox library: \(path)"
    case .invalidYAML(let problem): "Invalid YAML: \(problem)"
    case .unknownContentRoot(let id): "No content root named \(id)"
    case .unreachableContentRoot(let id): "Content root \(id) isn't reachable"
    case .noSuchList(let name): "No list named \(name)"
    case .noSuchListItem(let index): "No item \(index) in the list"
    case .notInLibrary(let path): "Not in the library: \(path)"
    case .invalidQuery(let problem): "Invalid search: \(problem)"
    case .aliasInUse(let alias, let canonical): "\(alias) is already an alias of \(canonical)"
    case .organizingIsOff: "Organizing is off for this library (organize: false in _longbox.yml)"
    case .unknownElement(let element): "ComicInfo.xml has no element \(element)"
    case .invalidValue(let element, let value): "\(element) can't be \(value)"
    case .destinationExists(let path): "Already there: \(path)"
    case .destinationInsideLibrary(let path): "Can't sync into the library itself: \(path)"
    case .credentialsNotPrivate(let path): "\(path) can be read by others: run chmod 600 on it"
    case .noSuchMatch(let id): "No match \(id)"
    case .noSuchPage(let number): "No page \(number)"
    case .unreadableImage(let name): "Can't read the image \(name)"
    case .noSuchSource(let name): "No source named \(name)"
    case .sourceExists(let name): "A source named \(name) is already registered"
    case .invalidSourceURL(let url): "An OPDS source's URL is http or https: \(url)"
    case .notAComicRackList(let path): "\(path) is not a ComicRack reading list"
    }
  }
}
