//
// PendingChange.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox {
  /// An edit or move queued while the issue's content root, or its destination, is unreachable,
  /// kept in `_longbox/pending/<uuid>.yml`.
  public struct PendingChange: Equatable, Sendable {
    /// The file name, without `.yml`: a lowercase UUID.
    public var id: String
    public var created: Date?
    /// The issue, as it was when the change was queued.
    public var reference: IssueReference
    public var kind: PendingKind
    /// For an edit: `ComicInfo.xml` element names and their new values; an empty value clears one.
    public var changes: [String: String]
    /// For a move: where the file goes, as a content root and path.
    public var destination: IssueReference?

    public init(
      id: String = UUID().uuidString.lowercased(), created: Date? = Date(), reference: IssueReference,
      kind: PendingKind, changes: [String: String] = [:], destination: IssueReference? = nil
    ) {
      self.id = id
      self.created = created
      self.reference = reference
      self.kind = kind
      self.changes = changes
      self.destination = destination
    }

    /// The change in the YAML text of its file.
    public init(id: String, yaml: String) throws {
      let mapping = try YAMLNodes.mapping(fromYAML: yaml)
      guard let kind = YAMLNodes.text(mapping["kind"]).flatMap(PendingKind.init(rawValue:)) else {
        throw LongboxError.invalidYAML("pending change \(id) has no kind")
      }
      var changes: [String: String] = [:]
      for (element, value) in mapping["changes"]?.mapping ?? Node.Mapping([]) {
        guard let element = YAMLNodes.text(element) else { continue }
        changes[element] = YAMLNodes.text(value) ?? ""
      }
      self.init(
        id: id,
        created: YAMLNodes.time(mapping["created"]),
        reference: IssueReference(node: mapping["ref"]),
        kind: kind,
        changes: changes,
        destination: mapping["destination"].map { IssueReference(node: $0) }
      )
    }

    /// The YAML text of the change's file.
    public func yaml() throws -> String {
      var pairs: [(String, Node)] = []
      if let created { pairs.append(("created", YAMLNodes.time(created))) }
      pairs.append(("ref", reference.node))
      pairs.append(("kind", YAMLNodes.string(kind.rawValue)))
      if kind == .edit {
        pairs.append(("changes", YAMLNodes.mapping(changes.keys.sorted().map { ($0, YAMLNodes.string(changes[$0] ?? "")) })))
      }
      if let destination { pairs.append(("destination", destination.node)) }
      return try YAMLNodes.serialized(YAMLNodes.mapping(pairs))
    }
  }
}
