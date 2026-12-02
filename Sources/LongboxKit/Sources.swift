//
// Sources.swift
// LongboxKit
//

import ComicBook
import ComicBookSource
import ComicBookSourceOPDS
import Foundation

extension Longbox {
  /// A library's comic book sources, with the logins to use them, as a `Sendable` value an actor
  /// can hold and use while the library is busy elsewhere.
  ///
  /// Make one with ``Library/sources(credentials:session:)``. It's a snapshot: sources registered
  /// later need a new one.
  public struct Sources: Sendable {
    public let registrations: [SourceRegistration]
    /// The library's metadata root, which relative folder roots are relative to.
    public let metadataRoot: URL
    public let credentials: Credentials
    public let session: URLSession

    public init(registrations: [SourceRegistration], metadataRoot: URL, credentials: Credentials, session: URLSession) {
      self.registrations = registrations
      self.metadataRoot = metadataRoot
      self.credentials = credentials
      self.session = session
    }

    /// The source named `name`, in any case.
    ///
    /// An OPDS source signs in with its login in ``credentials``, matched by its exact name, or else
    /// asks anonymously.
    ///
    /// - Throws: ``LongboxError/noSuchSource(_:)`` when there's none.
    public func source(named name: String) throws -> any ComicBookSource.Source {
      let registration = try registration(named: name)
      switch registration.kind {
      case .folder:
        return ComicBookSource.FolderSource(root: try folder(of: registration), name: registration.name)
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
      sourceNamed name: String, groupID: String? = nil, cursor: String? = nil
    ) async throws -> ComicBookSource.Listing {
      let group = groupID.map { ComicBookSource.Group(id: $0, title: $0) }
      return try await source(named: name).browse(group, cursor: cursor)
    }

    /// What every source finds for `query`: the first page of each, in registration order.
    public func search(_ query: String) async throws -> [FoundSourceItem] {
      var found: [FoundSourceItem] = []
      for registration in registrations {
        let listing = try await source(named: registration.name).search(for: query)
        found.append(contentsOf: listing.items.map { FoundSourceItem(source: registration.name, item: $0) })
      }
      return found
    }

    /// Downloads the items with `itemIDs` from the source named `sourceName` into `folder`,
    /// reporting each one's `progress`, and returns the files.
    ///
    /// Each item is titled with the last part of its id, without its extension, which a download is
    /// named after when its URL doesn't end in a comic file name.
    public func download(
      itemIDs: [String], from sourceName: String, to folder: URL,
      progress: @escaping @Sendable (ItemDownloadProgress) -> Void = { _ in }
    ) async throws -> [URL] {
      let source = try source(named: sourceName)
      var files: [URL] = []
      for id in itemIDs {
        let title = ((id as NSString).lastPathComponent as NSString).deletingPathExtension
        files.append(
          try await source.download(ComicBookSource.Item(id: id, title: title), to: folder) { itemProgress in
            progress(ItemDownloadProgress(itemID: id, progress: itemProgress))
          })
      }
      return files
    }

    /// The cover of `item` from the source named `sourceName`, or nil when it has none.
    ///
    /// From an OPDS catalog, its cover link is fetched, signing in when the link is on the catalog's
    /// own server (its scheme, host and port), as downloads do. From a folder, the cover thumbnail
    /// is made from the comic file.
    public func cover(of item: ComicBookSource.Item, from sourceName: String) async throws -> Data? {
      let registration = try registration(named: sourceName)
      switch registration.kind {
      case .folder:
        let file = try folder(of: registration).appending(path: item.id)
        return try? ComicBook(path: file.path).coverThumbnail()
      case .opds:
        guard let coverURL = item.coverURL else { return nil }
        var request = URLRequest(url: coverURL)
        request.setValue(Longbox.userAgent, forHTTPHeaderField: "User-Agent")
        if let login = credentials.sourceLogins[registration.name], let catalog = URL(string: registration.location),
          Self.isSameServer(coverURL, catalog)
        {
          let token = Data("\(login.username):\(login.password)".utf8).base64EncodedString()
          request.setValue("Basic \(token)", forHTTPHeaderField: "Authorization")
        }
        let (data, response) = try await session.data(for: request)
        guard let status = (response as? HTTPURLResponse)?.statusCode, (200..<300).contains(status) else { return nil }
        return data
      }
    }

    // MARK: - Private

    private func registration(named name: String) throws -> SourceRegistration {
      guard let registration = registrations.first(where: { $0.name.lowercased() == name.lowercased() }) else {
        throw LongboxError.noSuchSource(name)
      }
      return registration
    }

    private func folder(of registration: SourceRegistration) throws -> URL {
      let path = (registration.location as NSString).expandingTildeInPath
      return path.hasPrefix("/") ? URL(filePath: path) : metadataRoot.appending(path: path)
    }

    private static func isSameServer(_ first: URL, _ second: URL) -> Bool {
      first.scheme?.lowercased() == second.scheme?.lowercased() && first.host()?.lowercased() == second.host()?.lowercased()
        && first.port == second.port
    }
  }
}
