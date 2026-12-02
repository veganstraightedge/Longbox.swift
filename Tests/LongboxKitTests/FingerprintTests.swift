import Foundation
import Testing

@testable import LongboxKit

@Suite struct FingerprintTests {
  private let saga = "library/Publishers/Image/Saga v01 (2012)"

  @Test func hashesASmallFileWhole() throws {
    let fingerprint = try Longbox.Fingerprint.of(Fixtures.url("\(saga)/Saga v01 001 (2012).cbz"))
    #expect(fingerprint == "1f1c794a6a0e2f58c5ee12a9938c8f4fcd10f65727c6a9ef8599e9eb6c5e26c7")
  }

  @Test func hashesTheFirstAndLastChunksOfALargeFile() throws {
    let fingerprint = try Longbox.Fingerprint.of(Fixtures.url("\(saga)/Saga v01 003 (2012).cbz"))
    #expect(fingerprint == "493c561d4e307725af1d2f063d1b810f529b7277f192b8eb1f2b581286547f69")
  }
}
