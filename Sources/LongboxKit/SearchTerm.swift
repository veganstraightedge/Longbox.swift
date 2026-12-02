//
// SearchTerm.swift
// LongboxKit
//

extension Longbox {
  /// One term of a search query: every term has to match.
  public enum SearchTerm: Equatable, Hashable, Sendable {
    /// Text searched for in every full-text column.
    case text(String)
    /// A value a field has to match, as in `publisher:Image`.
    case field(SearchField, String)
    /// A whole value a field has to have, in any case, as in `publisher:="Image"`; an empty value
    /// matches issues without one.
    case exactField(SearchField, String)

    /// Whether this term names a field.
    public var isField: Bool {
      switch self {
      case .text: false
      case .field, .exactField: true
      }
    }
  }
}
