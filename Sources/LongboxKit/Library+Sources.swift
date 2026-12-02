//
// Library+Sources.swift
// LongboxKit
//

import ComicBookSource
import ComicBookSourceOPDS
import Foundation
import Yams

extension Longbox.Library {
  /// The comic book sources registered in `_longbox/sources.yml`, leaving out kinds it doesn't know.
  public func sourceRegistrations() throws -> [Longbox.SourceRegistration] {
    guard let yaml = try sourcesFile.text(slug: "sources") else { return [] }
    return try YAMLNodes.mapping(fromYAML: yaml)["sources"]?.sequence?.compactMap(Longbox.SourceRegistration.init(node:))
      ?? []
  }

  /// Registers a comic book source.
  ///
  /// - Throws: ``LongboxError/sourceExists(_:)`` when one with that name (in any case) is registered,
  ///   and ``LongboxError/invalidSourceURL(_:)`` for an OPDS catalog URL that isn't http or https.
  public func addSource(_ registration: Longbox.SourceRegistration) throws {
    var registrations = try sourceRegistrations()
    guard !registrations.contains(where: { $0.name.lowercased() == registration.name.lowercased() }) else {
      throw LongboxError.sourceExists(registration.name)
    }
    if registration.kind == .opds {
      let scheme = URL(string: registration.location)?.scheme?.lowercased()
      guard scheme == "http" || scheme == "https" else { throw LongboxError.invalidSourceURL(registration.location) }
    }
    registrations.append(registration)
    try writeSources(registrations)
  }

  /// Removes the source named `name`, in any case.
  ///
  /// - Throws: ``LongboxError/noSuchSource(_:)`` when there's none.
  public func removeSource(named name: String) throws {
    let registrations = try sourceRegistrations()
    guard registrations.contains(where: { $0.name.lowercased() == name.lowercased() }) else {
      throw LongboxError.noSuchSource(name)
    }
    try writeSources(registrations.filter { $0.name.lowercased() != name.lowercased() })
  }

  /// The registered source named `name`, in any case.
  ///
  /// An OPDS source signs in with its login in `credentials`, matched by its exact name, or else
  /// asks anonymously.
  ///
  /// - Throws: ``LongboxError/noSuchSource(_:)`` when there's none.
  public func source(
    named name: String, credentials: Longbox.Credentials = Longbox.Credentials(), session: URLSession = .shared
  ) throws -> any ComicBookSource.Source {
    guard let registration = try sourceRegistrations().first(where: { $0.name.lowercased() == name.lowercased() })
    else { throw LongboxError.noSuchSource(name) }
    switch registration.kind {
    case .folder:
      let path = (registration.location as NSString).expandingTildeInPath
      let root = path.hasPrefix("/") ? URL(filePath: path) : metadataRoot.appending(path: path)
      return ComicBookSource.FolderSource(root: root, name: registration.name)
    case .opds:
      guard let url = URL(string: registration.location) else {
        throw LongboxError.invalidSourceURL(registration.location)
      }
      let login = credentials.sourceLogins[registration.name]
      return OPDSSource(
        catalogURL: url, name: registration.name, username: login?.username, password: login?.password,
        userAgent: Longbox.userAgent, session: session)
    }
  }

  /// A page of a source's groups, then items: its top level, or a group's by its id, from `cursor`.
  public func browse(
    sourceNamed name: String, groupID: String? = nil, cursor: String? = nil,
    credentials: Longbox.Credentials = Longbox.Credentials(), session: URLSession = .shared
  ) async throws -> ComicBookSource.Listing {
    let source = try source(named: name, credentials: credentials, session: session)
    let group = groupID.map { ComicBookSource.Group(id: $0, title: $0) }
    return try await source.browse(group, cursor: cursor)
  }

  /// What every registered source finds for `query`: the first page of each, in registration order.
  public func search(
    sources query: String, credentials: Longbox.Credentials = Longbox.Credentials(), session: URLSession = .shared
  ) async throws -> [Longbox.FoundSourceItem] {
    var found: [Longbox.FoundSourceItem] = []
    for registration in try sourceRegistrations() {
      let source = try source(named: registration.name, credentials: credentials, session: session)
      let listing = try await source.search(for: query)
      found.append(contentsOf: listing.items.map { Longbox.FoundSourceItem(source: registration.name, item: $0) })
    }
    return found
  }

  /// Downloads the items with `itemIDs` from the source named `sourceName` into a temporary folder,
  /// then imports them into `Inbox/`, as ``importFiles(_:move:index:)`` does.
  ///
  /// Each item is titled with the last part of its id, without its extension, which a download is
  /// named after when its URL doesn't end in a comic file name.
  public func download(
    itemIDs: [String], from sourceName: String, index: Longbox.Index,
    credentials: Longbox.Credentials = Longbox.Credentials(), session: URLSession = .shared
  ) async throws -> [Longbox.ImportResult] {
    let source = try source(named: sourceName, credentials: credentials, session: session)
    let folder = FileManager.default.temporaryDirectory.appending(path: "longbox-download-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }

    var files: [URL] = []
    for id in itemIDs {
      let title = ((id as NSString).lastPathComponent as NSString).deletingPathExtension
      files.append(try await source.download(ComicBookSource.Item(id: id, title: title), to: folder))
    }
    return try importFiles(files, move: true, index: index)
  }

  private func writeSources(_ registrations: [Longbox.SourceRegistration]) throws {
    let yaml = try YAMLNodes.serialized(YAMLNodes.mapping([("sources", Node(registrations.map(\.node)))]))
    try sourcesFile.write(yaml, slug: "sources")
  }

  private var sourcesFile: StateFiles { StateFiles(folder: stateFolder) }
}
