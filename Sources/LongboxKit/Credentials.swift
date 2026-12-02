//
// Credentials.swift
// LongboxKit
//

import Foundation
import Yams

extension Longbox {
  /// The keys the command-line tools look details up with, which are never kept in a library.
  public struct Credentials: Equatable, Sendable {
    /// The Metron API token.
    public var metronToken: String?
    /// The Comic Vine API key.
    public var comicVineAPIKey: String?
    /// The logins for OPDS sources, by source name, from the file's `sources:`.
    public var sourceLogins: [String: SourceLogin]

    public init(
      metronToken: String? = nil, comicVineAPIKey: String? = nil, sourceLogins: [String: SourceLogin] = [:]
    ) {
      self.metronToken = metronToken
      self.comicVineAPIKey = comicVineAPIKey
      self.sourceLogins = sourceLogins
    }

    /// The keys in `METRON_TOKEN` and `COMIC_VINE_API_KEY`, or else in `file` (`metron_token`,
    /// `comic_vine_api_key`), and the OPDS source logins in `file`
    /// (`sources: {<name>: {username, password}}`).
    ///
    /// - Throws: ``LongboxError/credentialsNotPrivate(_:)`` when the file can be read by anyone
    ///   but its owner (its mode isn't 600).
    public static func load(
      environment: [String: String] = ProcessInfo.processInfo.environment, file: URL? = nil
    ) throws -> Credentials {
      let file = file ?? defaultFile(environment: environment)
      var fromFile = Credentials()
      if FileManager.default.fileExists(atPath: file.path) {
        let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
        let permissions = (attributes[.posixPermissions] as? NSNumber)?.intValue ?? 0
        guard permissions & 0o077 == 0 else { throw LongboxError.credentialsNotPrivate(file.path) }
        let mapping = try YAMLNodes.mapping(fromYAML: String(contentsOf: file, encoding: .utf8))
        fromFile = Credentials(
          metronToken: YAMLNodes.text(mapping["metron_token"]),
          comicVineAPIKey: YAMLNodes.text(mapping["comic_vine_api_key"]),
          sourceLogins: sourceLogins(in: mapping["sources"]))
      }
      return Credentials(
        metronToken: nonBlank(environment["METRON_TOKEN"]) ?? fromFile.metronToken,
        comicVineAPIKey: nonBlank(environment["COMIC_VINE_API_KEY"]) ?? fromFile.comicVineAPIKey,
        sourceLogins: fromFile.sourceLogins)
    }

    private static func sourceLogins(in node: Node?) -> [String: SourceLogin] {
      var logins: [String: SourceLogin] = [:]
      for (name, login) in node?.mapping ?? Node.Mapping([]) {
        guard let name = YAMLNodes.text(name), let username = YAMLNodes.text(login["username"]),
          let password = YAMLNodes.text(login["password"])
        else { continue }
        logins[name] = SourceLogin(username: username, password: password)
      }
      return logins
    }

    /// `$XDG_CONFIG_HOME/longbox/credentials.yml`, by default under `~/.config`.
    public static func defaultFile(environment: [String: String] = ProcessInfo.processInfo.environment) -> URL {
      let configHome =
        environment["XDG_CONFIG_HOME"].map { URL(filePath: $0) }
        ?? URL(filePath: environment["HOME"] ?? NSHomeDirectory()).appending(path: ".config")
      return configHome.appending(path: "longbox/credentials.yml")
    }

    private static func nonBlank(_ value: String?) -> String? {
      guard let value, !value.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
      return value
    }
  }
}
