//
// YAMLNodes.swift
// LongboxKit
//

import Foundation
import Yams

/// Builds and reads the YAML nodes of Longbox's files, so values come back as the type they went in.
enum YAMLNodes {
  /// A string, quoted when it would otherwise read back as something else, such as a number or a time.
  static func string(_ value: String) -> Node {
    let readsAsString = Resolver.default.resolveTag(of: Node(value)) == .str
    let style: Node.Scalar.Style = readsAsString ? .any : .singleQuoted
    return Node(value, Tag(.str), style)
  }

  /// A time, as Longbox writes times: a quoted ISO 8601 string in UTC.
  static func time(_ date: Date) -> Node {
    Node(Longbox.Timestamp.string(from: date), Tag(.str), .singleQuoted)
  }

  /// A whole number.
  static func integer(_ value: Int) -> Node {
    Node(String(value), Tag(.int))
  }

  /// `true` or `false`.
  static func boolean(_ value: Bool) -> Node {
    Node(value ? "true" : "false", Tag(.bool))
  }

  /// A list of strings.
  static func strings(_ values: [String]) -> Node {
    Node(values.map(string))
  }

  /// A mapping with its keys in the given order.
  static func mapping(_ pairs: [(String, Node)]) -> Node {
    Node(pairs.map { (string($0.0), $0.1) })
  }

  /// The text of a scalar, whatever type it resolves to, or nil for anything else.
  static func text(_ node: Node?) -> String? {
    guard let scalar = node?.scalar else { return nil }
    if node?.null != nil { return nil }
    return scalar.string
  }

  /// A time written as an ISO 8601 string, or nil.
  static func time(_ node: Node?) -> Date? {
    text(node).flatMap(Longbox.Timestamp.date(from:))
  }

  /// A list of strings, or empty.
  static func strings(_ node: Node?) -> [String] {
    node?.sequence?.compactMap { text($0) } ?? []
  }

  /// The YAML text of `node`, starting with `---` as Ruby's `YAML.dump` does.
  static func serialized(_ node: Node) throws -> String {
    try Yams.serialize(node: node, width: -1, allowUnicode: true, explicitStart: true)
  }

  /// The mapping at the top of `yaml`; empty when the text is empty.
  static func mapping(fromYAML yaml: String) throws -> Node.Mapping {
    guard let node = try Yams.compose(yaml: yaml) else { return Node.Mapping([]) }
    guard let mapping = node.mapping else { throw LongboxError.invalidYAML("not a mapping") }
    return mapping
  }
}
