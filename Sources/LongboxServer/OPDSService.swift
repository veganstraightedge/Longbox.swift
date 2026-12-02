//
// OPDSService.swift
// LongboxServer
//

import Foundation
import Hummingbird

/// Runs the OPDS server over HTTP with Hummingbird.
///
/// It listens on 127.0.0.1:8080 unless told otherwise; bind 0.0.0.0 to serve the LAN. With a user
/// and password (given, or `LONGBOX_USER` and `LONGBOX_PASSWORD`), every request needs HTTP Basic auth.
public struct OPDSService: Sendable {
  public static let defaultBind = "127.0.0.1"
  public static let defaultPort = 8080

  public let server: OPDSServer
  public let bind: String
  public let port: Int
  public let user: String?
  public let password: String?

  public init(
    server: OPDSServer, bind: String? = nil, port: Int? = nil, user: String? = nil, password: String? = nil,
    environment: [String: String] = ProcessInfo.processInfo.environment
  ) {
    self.server = server
    self.bind = bind ?? Self.defaultBind
    self.port = port ?? Self.defaultPort
    self.user = Self.present(user) ?? Self.present(environment["LONGBOX_USER"])
    self.password = Self.present(password) ?? Self.present(environment["LONGBOX_PASSWORD"])
  }

  /// The catalog's address.
  public var url: String { "http://\(bind):\(port)/opds" }

  /// Whether requests need HTTP Basic auth: there's both a user and a password.
  public var requiresAuthentication: Bool { user != nil && password != nil }

  /// The Hummingbird application, to run or to test.
  public func application() -> some ApplicationProtocol {
    let responder = OPDSResponder(
      server: server, user: requiresAuthentication ? user : nil, password: requiresAuthentication ? password : nil)
    return Application(
      responder: responder,
      configuration: ApplicationConfiguration(address: .hostname(bind, port: port), serverName: "Longbox"))
  }

  /// Serves until the process is stopped.
  public func run() async throws {
    try await application().runService()
  }

  private static func present(_ value: String?) -> String? {
    guard let value, !value.isEmpty else { return nil }
    return value
  }
}
