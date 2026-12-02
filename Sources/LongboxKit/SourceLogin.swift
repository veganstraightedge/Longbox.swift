//
// SourceLogin.swift
// LongboxKit
//

extension Longbox {
  /// The username and password an OPDS source signs in with.
  public struct SourceLogin: Equatable, Hashable, Sendable {
    public var username: String
    public var password: String

    public init(username: String, password: String) {
      self.username = username
      self.password = password
    }
  }
}
