//
// Library.swift
// LongboxKit
//

import CryptoKit
import Foundation

extension Longbox {
  /// A comic library: a metadata root holding `_longbox.yml` and `_longbox/`, and the content roots
  /// holding its comic files.
  public struct Library {
    /// The name of the library's settings file.
    public static let configurationFilename = "_longbox.yml"

    /// The name of the folder holding the library's Lists, progress and other state.
    public static let stateFolderName = "_longbox"

    /// The folder of unsorted comics in a content root.
    public static let inboxFolderName = "Inbox"

    /// The folder of organized comics in a content root.
    public static let publishersFolderName = "Publishers"

    /// The folder holding `_longbox.yml` and `_longbox/`.
    public let metadataRoot: URL

    /// The library's settings, as read from `_longbox.yml`. ``save()`` writes them back.
    public var configuration: Configuration

    /// Opens the library whose metadata root is `folder`.
    ///
    /// Opening never writes `_longbox.yml`: nothing but ``save()`` does.
    ///
    /// - Throws: ``LongboxError/notALibrary(_:)`` when the folder has no `_longbox.yml`.
    public init(at folder: URL) throws {
      metadataRoot = folder.standardizedFileURL
      let file = metadataRoot.appending(path: Self.configurationFilename)
      guard FileManager.default.fileExists(atPath: file.path) else {
        throw LongboxError.notALibrary(metadataRoot.path)
      }
      configuration = try Configuration(yaml: String(contentsOf: file, encoding: .utf8))
    }

    /// The id of a library with none in its `_longbox.yml`: the first 32 hex characters of the
    /// SHA-256 of its metadata root's absolute, standardized path, as a lowercase UUID.
    public static func derivedID(for metadataRoot: URL) -> String {
      let path = metadataRoot.standardizedFileURL.path
      let hex = SHA256.hash(data: Data(path.utf8)).map { String(format: "%02x", $0) }.joined()
      let digits = Array(hex.prefix(32))
      return [0..<8, 8..<12, 12..<16, 16..<20, 20..<32].map { String(digits[$0]) }.joined(separator: "-")
    }

    /// Makes a new library in `folder`, as `init.rb` did: `_longbox.yml`, `Inbox/` and `Publishers/`.
    ///
    /// The publishers are the folders already in `Publishers/`, if there is one.
    ///
    /// - Throws: ``LongboxError/alreadyALibrary(_:)`` when the folder has a `_longbox.yml`.
    @discardableResult
    public static func create(at folder: URL) throws -> Library {
      let root = folder.standardizedFileURL
      let fileManager = FileManager.default
      guard !fileManager.fileExists(atPath: root.appending(path: configurationFilename).path) else {
        throw LongboxError.alreadyALibrary(root.path)
      }

      let publishersFolder = root.appending(path: publishersFolderName)
      try fileManager.createDirectory(at: root.appending(path: inboxFolderName), withIntermediateDirectories: true)
      try fileManager.createDirectory(at: publishersFolder, withIntermediateDirectories: true)

      var configuration = Configuration()
      configuration.version = 1
      configuration.created = Date()
      configuration.id = derivedID(for: root)
      configuration.publishers = try FolderListing.folderNames(in: publishersFolder)
      configuration.publisherAliases = [:]
      configuration.tags = []
      try write(configuration, to: root)

      return try Library(at: root)
    }

    /// The library's identity, a lowercase UUID.
    public var id: String { configuration.id ?? Self.derivedID(for: metadataRoot) }

    /// The library's name: its `name` setting, or else its metadata root folder's name.
    public var name: String { configuration.name ?? metadataRoot.lastPathComponent }

    /// The folder holding the library's Lists, progress and other state: `_longbox/`.
    public var stateFolder: URL { metadataRoot.appending(path: Self.stateFolderName) }

    /// Writes ``configuration`` to `_longbox.yml`, restamping `updated`.
    ///
    /// Besides the keys it was read with, it writes `version`, `created`, `updated` and `id`; other
    /// settings left at their defaults aren't written out.
    public mutating func save() throws {
      configuration.version = configuration.version
      configuration.updated = Date()
      if configuration.created == nil { configuration.created = configuration.updated }
      if configuration.id == nil { configuration.id = id }
      try Self.write(configuration, to: metadataRoot)
    }

    // MARK: - Content roots

    /// The content root named `id`.
    ///
    /// - Throws: ``LongboxError/unknownContentRoot(_:)`` when `_longbox.yml` lists none.
    public func contentRoot(id: String) throws -> ContentRoot {
      guard let root = configuration.contentRoots.first(where: { $0.id == id }) else {
        throw LongboxError.unknownContentRoot(id)
      }
      return root
    }

    /// The folder of a content root, with a relative path resolved against the metadata root.
    public func url(of root: ContentRoot) -> URL {
      let path = (root.path as NSString).expandingTildeInPath
      if path.hasPrefix("/") { return URL(filePath: path, directoryHint: .isDirectory).standardizedFileURL }
      return metadataRoot.appending(path: path, directoryHint: .isDirectory).standardizedFileURL
    }

    /// Whether a content root's folder is there now; a drive that isn't plugged in isn't.
    public func isReachable(_ root: ContentRoot) -> Bool {
      var isDirectory: ObjCBool = false
      return FileManager.default.fileExists(atPath: url(of: root).path, isDirectory: &isDirectory)
        && isDirectory.boolValue
    }

    /// Whether a content root is the metadata root itself.
    public func isMetadataRoot(_ root: ContentRoot) -> Bool {
      url(of: root).path == metadataRoot.path
    }

    /// Writes the marker file into each reachable content root that isn't the metadata root, if it
    /// has none, and refreshes its backup of `_longbox.yml` and `_longbox/`.
    public func refreshMarkersAndBackups() throws {
      for root in configuration.contentRoots where isReachable(root) && !isMetadataRoot(root) {
        let folder = url(of: root)
        if try ContentRootMarker(at: folder) == nil {
          try ContentRootMarker(libraryID: id, rootID: root.id, created: Date()).write(to: folder)
        }
        try refreshBackup(in: folder)
      }
    }

    // MARK: - Private

    private static func write(_ configuration: Configuration, to root: URL) throws {
      let file = root.appending(path: configurationFilename)
      try configuration.yaml().write(to: file, atomically: true, encoding: .utf8)
    }

    private func refreshBackup(in folder: URL) throws {
      let fileManager = FileManager.default
      let backup = folder.appending(path: ContentRootMarker.backupFolderName)
      if fileManager.fileExists(atPath: backup.path) { try fileManager.removeItem(at: backup) }
      try fileManager.createDirectory(at: backup, withIntermediateDirectories: true)

      try fileManager.copyItem(
        at: metadataRoot.appending(path: Self.configurationFilename),
        to: backup.appending(path: Self.configurationFilename))
      if fileManager.fileExists(atPath: stateFolder.path) {
        try fileManager.copyItem(at: stateFolder, to: backup.appending(path: Self.stateFolderName))
      }
    }
  }
}
