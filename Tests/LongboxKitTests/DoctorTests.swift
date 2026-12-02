import Foundation
import Testing

@testable import LongboxKit

@Suite struct DoctorTests {
  @Test func findsProblems() throws {
    let scanned = try ScannedLibrary()
    let report = try scanned.library.doctor(index: scanned.index, deep: true)

    #expect(
      report.duplicates.map { $0.map(\.path) } == [
        ["Inbox/Saga v01 001 (2012) copy.cbz", "Publishers/Image/Saga v01 (2012)/Saga v01 001 (2012).cbz"]
      ])
    #expect(
      report.missingMetadata.map(\.path) == [
        "Inbox/broken.cbz", "Publishers/DC Comics/Sandman, The v02 (1989)/Sandman, The v02 001 (1989).cbz",
        "Inbox/Saga_002 (Image) (2012) (digital) (Son of Ultron-Empire).cbz",
      ])
    #expect(report.unreadable.map(\.path) == ["Inbox/broken.cbz"])
    #expect(report.notCBZ.map(\.path) == ["Inbox/with_comicinfo.cbr"])
    #expect(report.unreachableRoots.isEmpty)
  }

  @Test func worksFromTheIndexAloneUnlessDeep() throws {
    let scanned = try ScannedLibrary()
    let report = try scanned.library.doctor(index: scanned.index)
    #expect(report.unreadable.isEmpty)
    #expect(report.duplicates.count == 1)
    #expect(report.missingMetadata.count == 3)
    #expect(!report.isDeep)
  }

  @Test func skipsOpeningArchivesInUnreachableRoots() throws {
    var scanned = try ScannedLibrary()
    scanned.library.configuration.contentRoots = [
      Longbox.ContentRoot(id: "main", path: "/Volumes/LongboxSpecNeverMounted/Longbox")
    ]
    let report = try scanned.library.doctor(index: scanned.index, deep: true)
    #expect(report.unreadable.isEmpty)
    #expect(report.unreachableRoots == ["main"])
    #expect(report.duplicates.count == 1)
  }
}
