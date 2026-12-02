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

  /// Registers a comic book source.
  ///
  /// - Throws: ``LongboxError/sourceExists(_:)`` when one with that name (in any case) is registered.
  public func addSource(_ registration: Longbox.SourceRegistration) throws {
    var registrations = try sourceRegistrations()
    guard !registrations.contains(where: { $0.name.lowercased() == registration.name.lowercased() }) else {
      throw LongboxError.sourceExists(registration.name)
    }
    registrations.append(registration)
    let yaml = try YAMLNodes.serialized(YAMLNodes.mapping([("sources", Node(registrations.map(\.node)))]))
    try sourcesFile.write(yaml, slug: "sources")
  }

  /// The registered source named `name`, in any case.
  ///
  /// - Throws: ``LongboxError/noSuchSource(_:)`` when there's none.
  public func source(named name: String) throws -> any ComicBookSource.Source {
    guard let registration = try sourceRegistrations().first(where: { $0.name.lowercased() == name.lowercased() })
    else { throw LongboxError.noSuchSource(name) }
    switch registration.kind {
    case .folder:
      let path = (registration.root as NSString).expandingTildeInPath
      let root = path.hasPrefix("/") ? URL(filePath: path) : metadataRoot.appending(path: path)
      return ComicBookSource.FolderSource(root: root, name: registration.name)
    }
  }

  /// Downloads the items with `itemIDs` from the source named `sourceName` into a temporary folder,
  /// then imports them into `Inbox/`, as ``importFiles(_:move:index:)`` does.
  public func download(
    itemIDs: [String], from sourceName: String, index: Longbox.Index
  ) async throws -> [Longbox.ImportResult] {
    let source = try source(named: sourceName)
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

  private var sourcesFile: StateFiles { StateFiles(folder: stateFolder) }
}
