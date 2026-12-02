//
// ContentRootMarker.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox {
  /// The `_longbox-content.yml` in a content root that isn't the metadata root: which library and
  /// root the folder is, so a drive found on its own can be matched back to its library.
  public struct ContentRootMarker: Equatable, Sendable {
    /// The marker's file name.
    public static let filename = "_longbox-content.yml"

    /// The folder beside the marker holding a copy of `_longbox.yml` and `_longbox/`.
    public static let backupFolderName = "_longbox-backup"

    /// The id of the library the folder belongs to.
    public var libraryID: String

    /// The id of the content root the folder is.
    public var rootID: String

    /// When the marker was written.
    public var created: Date?

    public init(libraryID: String, rootID: String, created: Date?) {
      self.libraryID = libraryID
      self.rootID = rootID
      self.created = created
    }

    /// The marker in `folder`, or nil when it has none.
    public init?(at folder: URL) throws {
      let file = folder.appending(path: Self.filename)
      guard FileManager.default.fileExists(atPath: file.path) else { return nil }
      let mapping = try YAMLNodes.mapping(fromYAML: String(contentsOf: file, encoding: .utf8))
      guard let libraryID = YAMLNodes.text(mapping["library_id"]), let rootID = YAMLNodes.text(mapping["root_id"])
      else { throw LongboxError.invalidYAML("\(file.path) needs library_id and root_id") }
      self.init(libraryID: libraryID, rootID: rootID, created: YAMLNodes.time(mapping["created"]))
    }

    /// Writes the marker into `folder`.
    public func write(to folder: URL) throws {
      var pairs: [(String, Node)] = [
        ("library_id", YAMLNodes.string(libraryID)), ("root_id", YAMLNodes.string(rootID)),
      ]
      if let created { pairs.append(("created", YAMLNodes.time(created))) }
      let yaml = try YAMLNodes.serialized(YAMLNodes.mapping(pairs))
      try yaml.write(to: folder.appending(path: Self.filename), atomically: true, encoding: .utf8)
    }
  }
}
