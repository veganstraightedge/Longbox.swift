//
// ConfigurationList.swift
// LongboxKit
//

extension Longbox {
  /// A list of strings in `_longbox.yml` that values can be added to and removed from.
  public enum ConfigurationList: String, CaseIterable, Sendable {
    case exceptions
    case publishers
    case tags
  }
}
