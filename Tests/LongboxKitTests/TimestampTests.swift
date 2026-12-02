import Foundation
import Testing

@testable import LongboxKit

@Suite struct TimestampTests {
  @Test func writesISO8601InUTCWithoutFractions() {
    let date = Date(timeIntervalSince1970: 1_764_637_235.75)
    #expect(Longbox.Timestamp.string(from: date) == "2025-12-02T01:00:35Z")
  }

  @Test func reads() {
    #expect(Longbox.Timestamp.date(from: "2025-12-02T01:00:35Z") == Date(timeIntervalSince1970: 1_764_637_235))
  }

  @Test func readsAnOffset() {
    #expect(Longbox.Timestamp.date(from: "2025-12-01T17:00:35-08:00") == Date(timeIntervalSince1970: 1_764_637_235))
  }

  @Test func readsNothingFromNonsense() {
    #expect(Longbox.Timestamp.date(from: "yesterday") == nil)
  }
}
