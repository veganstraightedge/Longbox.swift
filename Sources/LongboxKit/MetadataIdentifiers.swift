//
// MetadataIdentifiers.swift
// LongboxKit
//

import Foundation

extension Longbox {
  /// An issue's ids in the online comic databases, read from its `Web` links.
  public struct MetadataIdentifiers: Equatable, Hashable, Sendable {
    /// The Metron issue slug, from `metron.cloud/issue/<slug>/`.
    public var metron: String?

    /// The Comic Vine issue id, the number after `4000-` in a `comicvine.gamespot.com` link.
    public var comicVine: String?

    /// The Grand Comics Database issue id, from `comics.org/issue/<id>/`.
    public var grandComicsDatabase: String?

    public init(metron: String? = nil, comicVine: String? = nil, grandComicsDatabase: String? = nil) {
      self.metron = metron
      self.comicVine = comicVine
      self.grandComicsDatabase = grandComicsDatabase
    }

    /// The ids in `webLinks`; the first link for each database wins.
    public init(webLinks: [String]) {
      for link in webLinks {
        guard let url = URL(string: link), let host = url.host()?.lowercased() else { continue }
        let parts = url.pathComponents.filter { $0 != "/" }

        if host.hasSuffix("metron.cloud"), parts.count >= 2, parts[0] == "issue", metron == nil {
          metron = parts[1]
        } else if host.hasSuffix("comicvine.gamespot.com"), comicVine == nil,
          let id = parts.first(where: { $0.hasPrefix("4000-") })?.dropFirst(5), !id.isEmpty
        {
          comicVine = String(id)
        } else if host.hasSuffix("comics.org"), parts.count >= 2, parts[0] == "issue", grandComicsDatabase == nil {
          grandComicsDatabase = parts[1]
        }
      }
    }

    /// Whether there are no ids at all.
    public var isEmpty: Bool { metron == nil && comicVine == nil && grandComicsDatabase == nil }
  }
}
