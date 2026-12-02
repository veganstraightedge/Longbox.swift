import Foundation
import Testing

@testable import LongboxKit

@Suite struct CredentialsTests {
  /// A copy of the fixture credentials file with `permissions`.
  private func credentialsFile(permissions: Int) throws -> URL {
    let file = try Fixtures.copy("credentials/credentials.yml")
    try FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: file.path)
    return file
  }

  @Test func readsTheEnvironmentFirst() throws {
    let credentials = try Longbox.Credentials.load(
      environment: ["METRON_TOKEN": "token", "COMIC_VINE_API_KEY": "key"], file: credentialsFile(permissions: 0o600))
    #expect(credentials.metronToken == "token")
    #expect(credentials.comicVineAPIKey == "key")
  }

  @Test func readsAPrivateFile() throws {
    let credentials = try Longbox.Credentials.load(environment: [:], file: credentialsFile(permissions: 0o600))
    #expect(credentials.metronToken == "token-from-file")
    #expect(credentials.comicVineAPIKey == "key-from-file")
  }

  @Test func readsSourceLogins() throws {
    let credentials = try Longbox.Credentials.load(environment: [:], file: credentialsFile(permissions: 0o600))
    #expect(credentials.sourceLogins == ["Friend's Longbox": Longbox.SourceLogin(username: "reader", password: "secret")])
  }

  @Test func refusesAFileOthersCanRead() throws {
    let file = try credentialsFile(permissions: 0o644)
    #expect(throws: LongboxError.credentialsNotPrivate(file.path)) {
      try Longbox.Credentials.load(environment: [:], file: file)
    }
  }

  @Test func hasNoneWithoutEither() throws {
    let file = try Fixtures.temporaryFolder().appending(path: "credentials.yml")
    let credentials = try Longbox.Credentials.load(environment: [:], file: file)
    #expect(credentials.metronToken == nil)
    #expect(credentials.comicVineAPIKey == nil)
  }

  @Test func livesInTheConfigFolder() {
    #expect(
      Longbox.Credentials.defaultFile(environment: ["HOME": "/Users/reader"]).path
        == "/Users/reader/.config/longbox/credentials.yml")
    #expect(
      Longbox.Credentials.defaultFile(environment: ["XDG_CONFIG_HOME": "/config"]).path
        == "/config/longbox/credentials.yml")
  }
}
