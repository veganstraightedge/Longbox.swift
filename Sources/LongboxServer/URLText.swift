//
// URLText.swift
// LongboxServer
//

import Foundation

/// Escapes and reads the text in URLs as the Ruby server does, so both serve the same hrefs.
enum URLText {
  /// Characters left as they are in a path segment: letters, digits and `-._~` (Ruby's `ERB::Util.url_encode`).
  private static let unreserved = CharacterSet(
    charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")

  /// Characters left as they are in a form value: letters, digits and `*-._` (Ruby's `URI.encode_www_form`).
  private static let formUnreserved = CharacterSet(
    charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789*-._")

  /// `text` escaped for a path segment: a space is `%20`.
  static func pathEscaped(_ text: String) -> String {
    text.addingPercentEncoding(withAllowedCharacters: unreserved) ?? text
  }

  /// `parameters` as a query, `name=value&…`, with a space as `+`.
  static func form(_ parameters: [(String, String)]) -> String {
    parameters.map { "\(formEscaped($0.0))=\(formEscaped($0.1))" }.joined(separator: "&")
  }

  /// The parameters in a query, with `+` read as a space; the first of a repeated name wins.
  static func parameters(inQuery query: String) -> [String: String] {
    var parameters: [String: String] = [:]
    for pair in query.split(separator: "&") {
      let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
      let name = formUnescaped(parts[0])
      if parameters[name] == nil { parameters[name] = parts.count > 1 ? formUnescaped(parts[1]) : "" }
    }
    return parameters
  }

  /// A path segment with its percent escapes read.
  static func pathUnescaped(_ text: String) -> String {
    text.removingPercentEncoding ?? text
  }

  private static func formEscaped(_ text: String) -> String {
    (text.addingPercentEncoding(withAllowedCharacters: formUnreserved.union(.init(charactersIn: " "))) ?? text)
      .replacingOccurrences(of: " ", with: "+")
  }

  private static func formUnescaped(_ text: String) -> String {
    let spaced = text.replacingOccurrences(of: "+", with: " ")
    return spaced.removingPercentEncoding ?? spaced
  }
}
