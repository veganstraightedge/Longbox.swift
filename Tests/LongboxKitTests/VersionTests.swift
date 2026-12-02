import Testing

@testable import LongboxKit

@Suite struct VersionTests {
  @Test func version() {
    #expect(Longbox.version == "0.2.0")
  }
}
