import Foundation
import Testing

@testable import LongboxKit

@Suite struct ConfigurationTests {
  private func configuration(_ name: String) throws -> Longbox.Configuration {
    let yaml = try String(contentsOf: Fixtures.url("configs/\(name)/_longbox.yml"), encoding: .utf8)
    return try Longbox.Configuration(yaml: yaml)
  }

  @Test func readsTheScriptsKeys() throws {
    let configuration = try configuration("legacy")
    #expect(configuration.version == 1)
    #expect(configuration.created == Longbox.Timestamp.date(from: "2025-12-25T22:17:27Z"))
    #expect(configuration.lastSynced == Longbox.Timestamp.date(from: "2026-12-02T02:11:53Z"))
    #expect(configuration.publishers == ["2000 AD", "DC Comics"])
    #expect(configuration.publisherAliases == ["DC Comics": ["DC"]])
    #expect(configuration.tags == ["(digital)"])
    #expect(configuration.exceptions == ["{Three}"])
  }

  @Test func defaults() throws {
    let configuration = try configuration("minimal")
    #expect(configuration.id == nil)
    #expect(configuration.name == nil)
    #expect(configuration.organize)
    #expect(configuration.filenameTemplate == "{series:sort} v{volume:2} {number:3} ({year})")
    #expect(configuration.contentRoots == [Longbox.ContentRoot(id: "main", path: ".")])
    #expect(configuration.inboxRoot == "main")
    #expect(configuration.publishersRoot == "main")
    #expect(configuration.lastSynced == nil)
  }

  @Test func emptyYAMLHasDefaults() throws {
    let configuration = try Longbox.Configuration(yaml: "")
    #expect(configuration.version == 1)
    #expect(configuration.publishers.isEmpty)
    #expect(configuration.publisherAliases.isEmpty)
  }

  @Test func readsTheNewKeys() throws {
    let configuration = try configuration("split")
    #expect(configuration.id == "3d2b1a00-0000-4000-8000-000000000001")
    #expect(configuration.name == "Split Library")
    #expect(!configuration.organize)
    #expect(configuration.filenameTemplate == "{series} #{number:3} ({year})")
    #expect(
      configuration.contentRoots == [
        Longbox.ContentRoot(id: "main", path: "."),
        Longbox.ContentRoot(id: "archive", path: "/Volumes/LongboxSpecNeverMounted/Longbox"),
      ])
    #expect(configuration.inboxRoot == "main")
    #expect(configuration.publishersRoot == "archive")
  }

  @Test func publishersRootDefaultsToTheInboxRoot() throws {
    var configuration = try configuration("split")
    configuration.publishersRoot = nil
    #expect(configuration.publishersRoot == "main")
    configuration.inboxRoot = "archive"
    #expect(configuration.publishersRoot == "archive")
  }

  @Test func migratesSyncDestinationToContentRoots() throws {
    let configuration = try configuration("legacy")
    #expect(
      configuration.contentRoots == [
        Longbox.ContentRoot(id: "main", path: "."),
        Longbox.ContentRoot(id: "archive", path: "/Volumes/LongboxSpecNeverMounted/Longbox"),
      ])
    #expect(configuration.inboxRoot == "main")
    #expect(configuration.publishersRoot == "archive")
    // sync.rb still reads it, so it's never removed.
    #expect(configuration.syncDestination == "/Volumes/LongboxSpecNeverMounted/Longbox")
    #expect(
      try Longbox.Configuration(yaml: configuration.yaml()).syncDestination
        == "/Volumes/LongboxSpecNeverMounted/Longbox")
  }

  @Test func keepsUnknownKeys() throws {
    let yaml = try configuration("minimal").yaml()
    #expect(yaml.contains("reading_mood: cozy"))
  }

  @Test func writesWhatItReads() throws {
    var configuration = try configuration("minimal")
    configuration.id = "abc"
    configuration.name = "Comics"
    configuration.organize = false
    configuration.publishers = ["Image"]
    configuration.publisherAliases = ["Image": ["Image Comics"], "DC Comics": ["DC"]]
    configuration.tags = ["(digital)"]
    configuration.exceptions = ["(Maybe)"]
    configuration.contentRoots = [
      Longbox.ContentRoot(id: "main", path: "."),
      Longbox.ContentRoot(id: "archive", path: "/Volumes/LongboxSpecNeverMounted/Archive"),
    ]
    configuration.publishersRoot = "archive"
    configuration.lastSynced = Longbox.Timestamp.date(from: "2026-12-02T09:00:00Z")

    let reread = try Longbox.Configuration(yaml: configuration.yaml())
    #expect(reread.id == "abc")
    #expect(reread.name == "Comics")
    #expect(!reread.organize)
    #expect(reread.publishers == ["Image"])
    #expect(reread.publisherAliases == ["Image": ["Image Comics"], "DC Comics": ["DC"]])
    #expect(reread.tags == ["(digital)"])
    #expect(reread.exceptions == ["(Maybe)"])
    #expect(reread.contentRoots.map(\.id) == ["main", "archive"])
    #expect(reread.publishersRoot == "archive")
    #expect(reread.lastSynced == Longbox.Timestamp.date(from: "2026-12-02T09:00:00Z"))
  }

  @Test func writesTimesAsQuotedStrings() throws {
    var configuration = try configuration("minimal")
    configuration.updated = Longbox.Timestamp.date(from: "2026-12-02T01:00:35Z")
    #expect(try configuration.yaml().contains("updated: '2026-12-02T01:00:35Z'"))
  }

  @Test func startsWithADocumentMarker() throws {
    #expect(try configuration("minimal").yaml().hasPrefix("---\n"))
  }
}
