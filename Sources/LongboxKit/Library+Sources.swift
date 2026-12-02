//
// Library+Sources.swift
// LongboxKit
//

import ComicBookSource
import Foundation
import Yams

extension Longbox.Library {
  /// The comic book sources registered in `_longbox/sources.yml`, leaving out kinds it doesn't know.
  public func sourceRegistrations() throws -> [Longbox.SourceRegistration] {
    guard let yaml = try sourcesFile.text(slug: "sources") else { return [] }
    return try YAMLNodes.mapping(fromYAML: yaml)["sources"]?.sequence?.compactMap(Longbox.SourceRegistration.init(node:))
      ?? []
  }

  /// The registered sources, with the logins in `credentials`, as a `Sendable` value.
  public func sources(
    credentials: Longbox.Credentials = Longbox.Credentials(), session: URLSession = .shared
  ) throws -> Longbox.Sources {
    Longbox.Sources(
      registrations: try sourceRegistrations(), metadataRoot: metadataRoot, credentials: credentials, session: session)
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

  /// The registered source named `name`, in any case, as ``Longbox/Sources/source(named:)`` gives it.
  public func source(
    named name: String, credentials: Longbox.Credentials = Longbox.Credentials(), session: URLSession = .shared
  ) throws -> any ComicBookSource.Source {
    try sources(credentials: credentials, session: session).source(named: name)
  }

  /// A page of a source's groups, then items: its top level, or a group's by its id, from `cursor`.
  nonisolated(nonsending) public func browse(
    sourceNamed name: String, groupID: String? = nil, cursor: String? = nil,
    credentials: Longbox.Credentials = Longbox.Credentials(), session: URLSession = .shared
  ) async throws -> ComicBookSource.Listing {
    try await sources(credentials: credentials, session: session).browse(
      sourceNamed: name, groupID: groupID, cursor: cursor)
  }

  /// What every registered source finds for `query`: the first page of each, in registration order.
  nonisolated(nonsending) public func search(
    sources query: String, credentials: Longbox.Credentials = Longbox.Credentials(), session: URLSession = .shared
  ) async throws -> [Longbox.FoundSourceItem] {
    try await sources(credentials: credentials, session: session).search(query)
  }

  /// Downloads the items with `itemIDs` from the source named `sourceName` into a temporary folder,
  /// reporting each one's `progress`, then imports them into `Inbox/`, as
  /// ``importFiles(_:move:index:)`` does.
  nonisolated(nonsending) public func download(
    itemIDs: [String], from sourceName: String, index: Longbox.Index,
    credentials: Longbox.Credentials = Longbox.Credentials(), session: URLSession = .shared,
    progress: @escaping @Sendable (Longbox.ItemDownloadProgress) -> Void = { _ in }
  ) async throws -> [Longbox.ImportResult] {
    let folder = FileManager.default.temporaryDirectory.appending(path: "longbox-download-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }

    let files = try await sources(credentials: credentials, session: session).download(
      itemIDs: itemIDs, from: sourceName, to: folder, progress: progress)
    return try importFiles(files, move: true, index: index)
  }

  private func writeSources(_ registrations: [Longbox.SourceRegistration]) throws {
    let yaml = try YAMLNodes.serialized(YAMLNodes.mapping([("sources", Node(registrations.map(\.node)))]))
    try sourcesFile.write(yaml, slug: "sources")
  }

  private var sourcesFile: StateFiles { StateFiles(folder: stateFolder) }
}
