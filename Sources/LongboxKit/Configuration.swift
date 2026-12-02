//
// Configuration.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox {
  /// A library's `_longbox.yml`: its settings and the rules for cleaning file names.
  ///
  /// Keys it doesn't know are kept, so a file written by a newer Longbox, or by hand, loses nothing.
  /// Each setting has its default when its key is missing.
  public struct Configuration {
    /// The template file names are made from when no `filename_template` is set.
    public static let defaultFilenameTemplate = "{series:sort} v{volume:2} {number:3} ({year})"

    /// The id of the one content root a library has when no `content_roots` are set.
    public static let mainRootID = "main"

    /// The id given to the old `sync_destination` when it becomes a content root.
    public static let archiveRootID = "archive"

    private var mapping: Node.Mapping

    /// An empty configuration: every setting has its default.
    public init() {
      mapping = Node.Mapping([])
    }

    /// The configuration in the YAML text of a `_longbox.yml`, migrated to the current keys.
    public init(yaml: String) throws {
      mapping = try YAMLNodes.mapping(fromYAML: yaml)
      migrateSyncDestination()
    }

    /// The YAML text of this configuration, for writing to `_longbox.yml`.
    public func yaml() throws -> String {
      try YAMLNodes.serialized(.mapping(mapping))
    }

    // MARK: - Settings

    /// The format version: `1`.
    public var version: Int {
      get { mapping["version"]?.int ?? 1 }
      set { mapping["version"] = YAMLNodes.integer(newValue) }
    }

    /// When the library was made.
    public var created: Date? {
      get { YAMLNodes.time(mapping["created"]) }
      set { setTime(newValue, for: "created") }
    }

    /// When this file was last written.
    public var updated: Date? {
      get { YAMLNodes.time(mapping["updated"]) }
      set { setTime(newValue, for: "updated") }
    }

    /// The library's identity, a lowercase UUID, or nil until Longbox first writes the file.
    public var id: String? {
      get { YAMLNodes.text(mapping["id"]) }
      set { setString(newValue, for: "id") }
    }

    /// The library's name, or nil for the metadata root folder's name.
    public var name: String? {
      get { YAMLNodes.text(mapping["name"]) }
      set { setString(newValue, for: "name") }
    }

    /// Whether to keep the library organized, on by default.
    public var organize: Bool {
      get { mapping["organize"]?.bool ?? true }
      set { mapping["organize"] = YAMLNodes.boolean(newValue) }
    }

    /// The comicinfo `FilenameTemplate` that organized file names are made from.
    public var filenameTemplate: String {
      get { YAMLNodes.text(mapping["filename_template"]) ?? Self.defaultFilenameTemplate }
      set { setString(newValue, for: "filename_template") }
    }

    /// The folders holding the comic files: by default one root, `main`, at the metadata root.
    public var contentRoots: [ContentRoot] {
      get {
        guard let roots = mapping["content_roots"]?.sequence else {
          return [ContentRoot(id: Self.mainRootID, path: ".")]
        }
        return roots.compactMap { root in
          guard let id = YAMLNodes.text(root["id"]), let path = YAMLNodes.text(root["path"]) else { return nil }
          return ContentRoot(id: id, path: path)
        }
      }
      set {
        mapping["content_roots"] = Node(
          newValue.map { YAMLNodes.mapping([("id", YAMLNodes.string($0.id)), ("path", YAMLNodes.string($0.path))]) }
        )
      }
    }

    /// The content root `Inbox/` is in, by default the first content root.
    public var inboxRoot: String? {
      get { YAMLNodes.text(mapping["inbox_root"]) ?? contentRoots.first?.id }
      set { setString(newValue, for: "inbox_root") }
    }

    /// The content root `Publishers/` is in, by default the inbox root.
    public var publishersRoot: String? {
      get { YAMLNodes.text(mapping["publishers_root"]) ?? inboxRoot }
      set { setString(newValue, for: "publishers_root") }
    }

    /// The publishers the library knows.
    public var publishers: [String] {
      get { YAMLNodes.strings(mapping["publishers"]) }
      set { mapping["publishers"] = YAMLNodes.strings(newValue) }
    }

    /// Other names for publishers: each canonical name, and the names that mean it.
    public var publisherAliases: [String: [String]] {
      get {
        guard let aliases = mapping["publisher_aliases"]?.mapping else { return [:] }
        var result: [String: [String]] = [:]
        for (canonical, names) in aliases {
          guard let canonical = YAMLNodes.text(canonical) else { continue }
          result[canonical] = YAMLNodes.strings(names)
        }
        return result
      }
      set {
        let sorted = newValue.keys.sorted().map { ($0, YAMLNodes.strings(newValue[$0] ?? [])) }
        mapping["publisher_aliases"] = YAMLNodes.mapping(sorted)
      }
    }

    /// Junk to remove from file names when cleaning them.
    public var tags: [String] {
      get { YAMLNodes.strings(mapping["tags"]) }
      set { mapping["tags"] = YAMLNodes.strings(newValue) }
    }

    /// Entries in ``tags`` never to remove.
    public var exceptions: [String] {
      get { YAMLNodes.strings(mapping["exceptions"]) }
      set { mapping["exceptions"] = YAMLNodes.strings(newValue) }
    }

    /// When the library was last synced to a backup.
    public var lastSynced: Date? {
      get { YAMLNodes.time(mapping["last_synced"]) }
      set { setTime(newValue, for: "last_synced") }
    }

    /// The scripts' sync destination, which `sync.rb` still reads; when there are no
    /// ``contentRoots``, it becomes the `archive` root in memory, and it's never removed.
    public var syncDestination: String? {
      get { YAMLNodes.text(mapping["sync_destination"]) }
      set { setString(newValue, for: "sync_destination") }
    }

    /// The value of any other `key` as lines: a list one item per line, a scalar on one line, or else
    /// its YAML; nil when it isn't set.
    func rawLines(forKey key: String) -> [String]? {
      guard let node = mapping[key] else { return nil }
      if let text = YAMLNodes.text(node) { return [text] }
      if node.sequence != nil, node.sequence?.allSatisfy({ $0.scalar != nil }) == true {
        return YAMLNodes.strings(node)
      }
      let yaml = (try? Yams.serialize(node: node)) ?? ""
      return yaml.split(separator: "\n").map(String.init)
    }

    // MARK: - Private

    /// Turns the scripts' `sync_destination` into a second content root holding `Publishers/`.
    private mutating func migrateSyncDestination() {
      guard mapping["content_roots"] == nil, let destination = syncDestination else { return }
      contentRoots = [
        ContentRoot(id: Self.mainRootID, path: "."),
        ContentRoot(id: Self.archiveRootID, path: destination),
      ]
      inboxRoot = Self.mainRootID
      publishersRoot = Self.archiveRootID
    }

    private mutating func setString(_ value: String?, for key: String) {
      mapping[key] = value.map(YAMLNodes.string)
    }

    private mutating func setTime(_ value: Date?, for key: String) {
      mapping[key] = value.map(YAMLNodes.time)
    }
  }
}
