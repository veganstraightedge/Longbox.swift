import Foundation
import Testing

@testable import LongboxKit

@Suite struct ConfigurationEditingTests {
  private func configuration() throws -> Longbox.Configuration {
    try Longbox.Configuration(yaml: String(contentsOf: Fixtures.url("configs/legacy/_longbox.yml"), encoding: .utf8))
  }

  @Test func addsValuesSortedWithoutRepeats() throws {
    var configuration = try configuration()
    let added = configuration.add(["Image", "  Dark   Horse ", "DC Comics", ""], to: .publishers)
    #expect(added == ["Image", "Dark Horse"])
    // Sorted by code point, as config.rb's Ruby `sort` does.
    #expect(configuration.publishers == ["2000 AD", "DC Comics", "Dark Horse", "Image"])
  }

  @Test func removesValues() throws {
    var configuration = try configuration()
    let removed = configuration.remove(["(digital)", "(nope)"], from: .tags)
    #expect(removed == ["(digital)"])
    #expect(configuration.tags.isEmpty)
  }

  @Test func addsAPublisherAlias() throws {
    var configuration = try configuration()
    try configuration.addPublisherAlias("DC", for: "DC Comics")
    try configuration.addPublisherAlias("Detective Comics", for: "DC Comics")
    try configuration.addPublisherAlias("Image Comics", for: "Image")
    #expect(configuration.publisherAliases == ["DC Comics": ["DC", "Detective Comics"], "Image": ["Image Comics"]])
  }

  @Test func refusesAnAliasThatMeansAnotherPublisher() throws {
    var configuration = try configuration()
    #expect(throws: LongboxError.aliasInUse("DC", canonical: "DC Comics")) {
      try configuration.addPublisherAlias("DC", for: "Detective")
    }
  }

  @Test func removesAPublisherAlias() throws {
    var configuration = try configuration()
    #expect(configuration.removePublisherAlias("DC") == "DC Comics")
    #expect(configuration.publisherAliases.isEmpty)
    #expect(configuration.removePublisherAlias("DC") == nil)
  }

  @Test func canonicalizesAPublisher() throws {
    let configuration = try configuration()
    #expect(configuration.canonicalPublisher("dc") == "DC Comics")
    #expect(configuration.canonicalPublisher("DC Comics") == "DC Comics")
    #expect(configuration.canonicalPublisher("Image") == "Image")
  }

  @Test func describesAKey() throws {
    let configuration = try configuration()
    #expect(configuration.lines(forKey: "publishers") == ["2000 AD", "DC Comics"])
    #expect(configuration.lines(forKey: "publisher_aliases") == ["DC Comics:", "  - DC"])
    #expect(configuration.lines(forKey: "version") == ["1"])
    #expect(
      configuration.lines(forKey: "content_roots") == ["main: .", "archive: /Volumes/LongboxSpecNeverMounted/Longbox"])
    #expect(configuration.lines(forKey: "nope") == nil)
  }
}
